import 'package:akari/core/models/japanese_learning_item.dart';
import 'package:akari/core/models/network_status.dart';
import 'package:akari/core/models/speech_settings.dart';
import 'package:akari/core/services/preferences_service.dart';
import 'package:akari/core/utils/app_logger.dart';
import 'package:akari/features/dictionary/services/dictionary_repository.dart';
import 'package:akari/features/dictionary/services/jotoba_enricher.dart';
import 'package:akari/features/learning/data/curriculum_repository.dart';
import 'package:akari/features/learning/services/japanese_dictionary.dart';
import 'package:akari/features/learning/services/jmdict_fast_dictionary.dart';
import 'package:akari/features/learning/services/learning_card_service.dart';
import 'package:akari/features/learning/services/learning_pool_stats.dart';
import 'package:akari/features/learning/services/pronunciation_helper.dart';
import 'package:akari/platform/android/android_text_to_speech_service.dart';
import 'package:akari/platform/android/home_widget_bridge.dart';
import 'package:akari/platform/android/screen_wake_service.dart';
import 'package:akari/platform/text_to_speech_service.dart';
import 'package:flutter/foundation.dart';

enum AppBootstrapPhase {
  loading,
  onboarding,
  dictionarySetup,
  dictionaryError,
  ready,
}

/// Central app controller for V1 services and navigation phase.
class AppController extends ChangeNotifier {
  AppController({
    required this.preferences,
    JapaneseDictionary? dictionary,
    CurriculumRepository? curriculumRepository,
    LearningCardService? learningCardService,
    ScreenWakeService? screenWakeService,
    TextToSpeechService? textToSpeechService,
    DictionaryRepository? dictionaryRepository,
  }) : dictionary = dictionary ?? JmdictFastDictionary(),
       _curriculumRepository = curriculumRepository ?? CurriculumRepository(),
       screenWake = screenWakeService ?? ScreenWakeService(),
       tts = textToSpeechService ?? AndroidTextToSpeechService(),
       dictionaryRepository =
           dictionaryRepository ??
           DictionaryRepository(enricher: JotobaEnricher()) {
    learning =
        learningCardService ??
        LearningCardService(
          curriculumRepository: _curriculumRepository,
          dictionary: this.dictionary,
          preferences: preferences,
        );
  }

  final PreferencesService preferences;
  final JapaneseDictionary dictionary;
  final DictionaryRepository dictionaryRepository;
  final CurriculumRepository _curriculumRepository;
  late final LearningCardService learning;
  final ScreenWakeService screenWake;
  final TextToSpeechService tts;
  final HomeWidgetBridge homeWidget = HomeWidgetBridge();

  AppBootstrapPhase phase = AppBootstrapPhase.loading;
  String? dictionaryError;
  bool screenWakeAvailable = false;
  bool notificationsEnabled = false;
  bool fullScreenIntentAllowed = false;
  TtsAvailability ttsAvailability = TtsAvailability.unknown;
  NetworkStatus networkStatus = NetworkStatus.unknown;
  bool busy = false;

  /// Ready when notifications + full-screen intent are available for lock cards.
  bool get lockScreenCardAvailable =>
      notificationsEnabled && fullScreenIntentAllowed;

  String get jotobaStatusLabel {
    if (!preferences.onlineEnrichmentEnabled) return 'Disabled';
    return switch (networkStatus) {
      NetworkStatus.online =>
        dictionaryRepository.enricherLastError == null ? 'Available' : 'Error',
      NetworkStatus.offline => 'Offline',
      NetworkStatus.unknown => 'Checking…',
    };
  }

  JapaneseLearningItem? get currentItem => learning.current;

  bool get poolEmpty => learning.poolEmpty;

  static Future<AppController> create() async {
    final prefs = await PreferencesService.create();
    final controller = AppController(preferences: prefs);
    await controller.bootstrap();
    return controller;
  }

  Future<void> bootstrap() async {
    phase = AppBootstrapPhase.loading;
    notifyListeners();

    await learning.load();
    await refreshDiagnostics();

    if (!preferences.onboardingDone) {
      phase = AppBootstrapPhase.onboarding;
      notifyListeners();
      return;
    }

    await _initDictionaryAndReady();
  }

  Future<void> completeOnboarding() async {
    await preferences.setOnboardingDone(true);
    await _initDictionaryAndReady();
  }

  Future<void> retryDictionary() => _initDictionaryAndReady();

  Future<void> _initDictionaryAndReady() async {
    phase = AppBootstrapPhase.dictionarySetup;
    dictionaryError = null;
    busy = true;
    notifyListeners();

    try {
      await dictionary.initialize();
      await preferences.setDictionaryReadyOnce(true);
      await learning.initializeDictionaryPool();
      await learning.ensureCurrent();
      await _syncPlatformBindings();
      phase = AppBootstrapPhase.ready;
      AppLogger.d('App', 'Ready');
      await prefetchUpcomingEnrichment();
    } catch (e, st) {
      dictionaryError = e.toString();
      phase = AppBootstrapPhase.dictionaryError;
      AppLogger.e('App', e, st);
      await learning.ensureCurrent();
      await _syncPlatformBindings();
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> continueWithoutDictionary() async {
    await learning.ensureCurrent();
    await _syncPlatformBindings();
    phase = AppBootstrapPhase.ready;
    notifyListeners();
  }

  Future<void> _syncPlatformBindings() async {
    screenWake.listen(_onScreenWake);
    final enabled = preferences.learningCardsEnabled;
    await learning.syncLockScreenEnabled(enabled);
    await screenWake.setEnabled(enabled);
    await homeWidget.update();
    await _initTts();

    final pendingId = await screenWake.takePendingItemId();
    if (pendingId != null) {
      await learning.syncFromLockScreenPrefs();
      await homeWidget.update();
      notifyListeners();
    }
  }

  Future<void> _initTts() async {
    await tts.initialize();
    await tts.setSpeechRate(speechSpeedFromName(preferences.speechSpeed));
    ttsAvailability = await tts.availability();
    notifyListeners();
  }

  Future<void> _onScreenWake() async {
    if (!preferences.learningCardsEnabled) return;
    // Native already advanced the queue; sync UI without double-advancing.
    try {
      await learning.syncFromLockScreenPrefs();
      await homeWidget.update();
      notifyListeners();
    } catch (e, st) {
      AppLogger.e('App', e, st);
    }
  }

  Future<void> syncFromPlatform() async {
    await learning.syncFromLockScreenPrefs();
    notifyListeners();
  }

  Future<void> showNextCard() async {
    await learning.nextCard();
    await homeWidget.update();
    notifyListeners();
  }

  Future<void> speakCurrentItem([JapaneseLearningItem? item]) async {
    if (!preferences.pronunciationEnabled) return;
    final target = item ?? currentItem;
    if (target == null) return;
    if (ttsAvailability == TtsAvailability.needsGoogleTts ||
        ttsAvailability == TtsAvailability.missingLanguageData) {
      await openTtsSettings();
      notifyListeners();
      return;
    }
    if (ttsAvailability != TtsAvailability.ready) {
      await tts.initialize();
      ttsAvailability = await tts.availability();
      if (ttsAvailability == TtsAvailability.needsGoogleTts ||
          ttsAvailability == TtsAvailability.missingLanguageData) {
        await openTtsSettings();
        notifyListeners();
        return;
      }
      if (ttsAvailability != TtsAvailability.ready) {
        notifyListeners();
        return;
      }
    }
    final text = PronunciationHelper.speakTextForItem(target);
    final spoke = await tts.speakJapanese(text);
    if (!spoke) {
      ttsAvailability = await tts.availability();
      await openTtsSettings();
      notifyListeners();
    }
  }

  Future<void> setLearningCardsEnabled(bool enabled) async {
    await preferences.setLearningCardsEnabled(enabled);
    await learning.syncLockScreenEnabled(enabled);
    await screenWake.setEnabled(enabled);
    await homeWidget.update();
    notifyListeners();
  }

  Future<void> setPronunciationEnabled(bool enabled) async {
    await preferences.setPronunciationEnabled(enabled);
    notifyListeners();
  }

  Future<void> setSpeechSpeed(SpeechSpeed speed) async {
    await preferences.setSpeechSpeed(speed.name);
    await tts.setSpeechRate(speed);
    notifyListeners();
  }

  Future<void> setOnlineEnrichmentEnabled(bool enabled) async {
    await preferences.setOnlineEnrichmentEnabled(enabled);
    notifyListeners();
  }

  Future<void> setTypeEnabled(LearningItemType type, bool enabled) async {
    await preferences.setTypeEnabled(type, enabled);
    await _rebuildLearningPool();
  }

  Future<void> setJlptLevel(String level) async {
    await preferences.setJlptLevel(level);
    await _rebuildLearningPool();
  }

  Future<void> _rebuildLearningPool() async {
    await learning.refreshPool();
    await homeWidget.update();
    notifyListeners();
  }

  LearningPoolStats get poolStats => learning.poolStats;

  String get poolStatsLabel => learning.poolStats.summaryLabel;

  String get onlineStatusLabel {
    if (!preferences.onlineEnrichmentEnabled) return 'Offline mode';
    return switch (networkStatus) {
      NetworkStatus.online => 'Online · examples available',
      NetworkStatus.offline => 'Offline · local words only',
      NetworkStatus.unknown => 'Checking connection…',
    };
  }

  /// Prefetch Jotoba enrichment for upcoming cards when online.
  Future<void> prefetchUpcomingEnrichment() async {
    if (!preferences.onlineEnrichmentEnabled) return;
    if (networkStatus != NetworkStatus.online) return;
    for (final item in learning.upcomingItems()) {
      try {
        await dictionaryRepository.enrichItem(
          item,
          enrichmentEnabled: true,
        );
      } catch (_) {}
    }
  }

  Future<void> refreshDiagnostics() async {
    screenWakeAvailable = await screenWake.isAvailable();
    notificationsEnabled = await screenWake.areNotificationsEnabled();
    fullScreenIntentAllowed = await screenWake.canUseFullScreenIntent();
    await tts.initialize();
    ttsAvailability = await tts.availability();
    networkStatus = await dictionaryRepository.checkNetwork();
    if (phase == AppBootstrapPhase.ready) {
      await prefetchUpcomingEnrichment();
    }
    notifyListeners();
  }

  Future<void> openTtsSettings() async {
    final androidTts = tts;
    if (androidTts is AndroidTextToSpeechService) {
      await androidTts.openTtsSettings();
    }
    await refreshDiagnostics();
  }

  Future<void> openOverlayPermissionSettings() async {
    await screenWake.openOverlaySettings();
  }

  Future<void> openNotificationPermissionSettings() async {
    await screenWake.requestNotificationPermission();
    await screenWake.openNotificationSettings();
    await refreshDiagnostics();
  }

  Future<void> openFullScreenIntentPermissionSettings() async {
    await screenWake.openFullScreenIntentSettings();
    await refreshDiagnostics();
  }

  Future<void> previewLockScreenCard() async {
    await learning.ensureCurrent();
    if (!notificationsEnabled) {
      await openNotificationPermissionSettings();
      return;
    }
    if (!fullScreenIntentAllowed) {
      await openFullScreenIntentPermissionSettings();
      return;
    }
    final launched = await screenWake.showLockScreenCard();
    AppLogger.d('App', 'previewLockScreenCard launched=$launched');
  }

  @override
  void dispose() {
    screenWake.dispose();
    tts.dispose();
    super.dispose();
  }
}
