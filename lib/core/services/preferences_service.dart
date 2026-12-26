import 'package:akari/core/models/japanese_learning_item.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Lightweight preferences — no database in V1.
class PreferencesService {
  PreferencesService(this._prefs);

  final SharedPreferences _prefs;

  static const _keyOnboardingDone = 'onboarding_done';
  static const _keyLearningCardsEnabled = 'learning_cards_enabled';
  static const _keyJlptLevel = 'jlpt_level';
  static const _keyEnabledTypes = 'enabled_types';
  static const _keyLastItemId = 'last_item_id';
  static const _keyDictionaryReady = 'dictionary_ready_once';
  static const _keyPronunciationEnabled = 'pronunciation_enabled';
  static const _keySpeechSpeed = 'speech_speed';
  static const _keyOnlineEnrichmentEnabled = 'online_enrichment_enabled';

  static const _keyRecentItemIds = 'learning_recent_ids';

  static Future<PreferencesService> create() async {
    final prefs = await SharedPreferences.getInstance();
    return PreferencesService(prefs);
  }

  bool get onboardingDone => _prefs.getBool(_keyOnboardingDone) ?? false;

  Future<void> setOnboardingDone(bool value) =>
      _prefs.setBool(_keyOnboardingDone, value);

  bool get learningCardsEnabled =>
      _prefs.getBool(_keyLearningCardsEnabled) ?? true;

  Future<void> setLearningCardsEnabled(bool value) =>
      _prefs.setBool(_keyLearningCardsEnabled, value);

  String get jlptLevel => _prefs.getString(_keyJlptLevel) ?? 'N5';

  Future<void> setJlptLevel(String value) =>
      _prefs.setString(_keyJlptLevel, value);

  bool get dictionaryReadyOnce => _prefs.getBool(_keyDictionaryReady) ?? false;

  Future<void> setDictionaryReadyOnce(bool value) =>
      _prefs.setBool(_keyDictionaryReady, value);

  String? get lastItemId => _prefs.getString(_keyLastItemId);

  Future<void> setLastItemId(String? id) async {
    if (id == null) {
      await _prefs.remove(_keyLastItemId);
    } else {
      await _prefs.setString(_keyLastItemId, id);
    }
  }

  Set<LearningItemType> get enabledTypes {
    final raw = _prefs.getStringList(_keyEnabledTypes);
    if (raw == null || raw.isEmpty) {
      return LearningItemType.values.toSet();
    }
    return raw.map(LearningItemType.fromJson).toSet();
  }

  Future<void> setEnabledTypes(Set<LearningItemType> types) {
    return _prefs.setStringList(
      _keyEnabledTypes,
      types.map((e) => e.name).toList(),
    );
  }

  Future<void> setTypeEnabled(LearningItemType type, bool enabled) async {
    final next = {...enabledTypes};
    if (enabled) {
      next.add(type);
    } else {
      next.remove(type);
    }
    if (next.isEmpty) {
      // Keep at least one type so the pool is never empty.
      next.add(type);
    }
    await setEnabledTypes(next);
  }

  bool get pronunciationEnabled =>
      _prefs.getBool(_keyPronunciationEnabled) ?? true;

  Future<void> setPronunciationEnabled(bool value) =>
      _prefs.setBool(_keyPronunciationEnabled, value);

  String get speechSpeed => _prefs.getString(_keySpeechSpeed) ?? 'normal';

  Future<void> setSpeechSpeed(String value) =>
      _prefs.setString(_keySpeechSpeed, value);

  bool get onlineEnrichmentEnabled =>
      _prefs.getBool(_keyOnlineEnrichmentEnabled) ?? true;

  Future<void> setOnlineEnrichmentEnabled(bool value) =>
      _prefs.setBool(_keyOnlineEnrichmentEnabled, value);

  List<String> get recentItemIds =>
      _prefs.getStringList(_keyRecentItemIds) ?? const [];

  Future<void> setRecentItemIds(List<String> ids) =>
      _prefs.setStringList(_keyRecentItemIds, ids);
}
