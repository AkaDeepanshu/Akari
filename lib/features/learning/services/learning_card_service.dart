import 'dart:convert';
import 'dart:math';

import 'package:akari/core/models/japanese_learning_item.dart';
import 'package:akari/core/services/preferences_service.dart';
import 'package:akari/core/utils/app_logger.dart';
import 'package:akari/features/learning/data/curriculum_repository.dart';
import 'package:akari/features/learning/services/dictionary_learning_pool.dart';
import 'package:akari/features/learning/services/japanese_dictionary.dart';
import 'package:akari/features/learning/services/learning_pool_stats.dart';
import 'package:akari/features/learning/services/romanization_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Selects learning cards from JMdict (primary) + kana seeds (supplement).
class LearningCardService {
  LearningCardService({
    required CurriculumRepository curriculumRepository,
    required JapaneseDictionary dictionary,
    required PreferencesService preferences,
    DictionaryLearningPool? pool,
    RomanizationService? romanizationService,
    Random? random,
  }) : _curriculumRepository = curriculumRepository,
       _dictionary = dictionary,
       _preferences = preferences,
       _pool = pool ?? DictionaryLearningPool(dictionary: dictionary),
       _romanization = romanizationService ?? const RomanizationService(),
       _random = random ?? Random();

  static const lockScreenCardPrefKey = 'lock_screen_card_json';
  static const lockScreenQueuePrefKey = 'lock_screen_card_queue_json';
  static const lockScreenIndexPrefKey = 'lock_screen_card_index';
  static const lockScreenEnabledPrefKey = 'lock_screen_cards_enabled';
  static const recentIdsPrefKey = 'learning_recent_ids';

  final CurriculumRepository _curriculumRepository;
  final JapaneseDictionary _dictionary;
  final PreferencesService _preferences;
  final DictionaryLearningPool _pool;
  final RomanizationService _romanization;
  final Random _random;

  JapaneseLearningItem? _current;
  final List<String> _recentIds = [];
  bool _poolEmpty = false;

  JapaneseLearningItem? get current => _current;
  bool get poolEmpty => _poolEmpty;
  DictionaryLearningPool get pool => _pool;

  LearningPoolStats get poolStats => _pool.stats(
    jlptLevel: _preferences.jlptLevel,
    types: _preferences.enabledTypes,
  );

  Future<void> load() async {
    final seeds = await _curriculumRepository.loadKanaSeeds();
    _pool.setKanaSeeds(seeds);
    await _loadRecentIds();
  }

  /// Call after JMdict is initialized — builds the in-memory learning pool.
  Future<void> initializeDictionaryPool() async {
    await _pool.initialize();
    await _pool.warmCache(
      jlptLevel: _preferences.jlptLevel,
      types: _preferences.enabledTypes,
    );
  }

  Future<void> refreshPool() async {
    _pool.invalidateCache();
    _recentIds.clear();
    await _saveRecentIds();
    await _preferences.setLastItemId(null);
    await _pool.warmCache(
      jlptLevel: _preferences.jlptLevel,
      types: _preferences.enabledTypes,
    );
    await nextCard();
  }

  List<JapaneseLearningItem> _eligible() {
    return _pool.eligible(
      jlptLevel: _preferences.jlptLevel,
      types: _preferences.enabledTypes,
    );
  }

  int _antiRepeatWindow(int poolSize) {
    if (poolSize <= 1) return 1;
    return max(8, min(30, poolSize ~/ 3));
  }

  JapaneseLearningItem _emptyPoolCard() {
    final level = _preferences.jlptLevel;
    return JapaneseLearningItem(
      id: 'pool_empty',
      expression: '—',
      meanings: [
        if (!_dictionary.isReady)
          'Getting your word library ready…'
        else
          'No words match your level and card types. '
              'Try another level or turn on more card types in Settings.',
      ],
      type: LearningItemType.vocabulary,
      jlptLevel: level,
    );
  }

  Future<JapaneseLearningItem> nextCard({bool advance = true}) async {
    var eligible = _eligible();

    // Cold cache — try live random sample from full JMdict.
    if (eligible.isEmpty && _dictionary.isReady) {
      final sampled = await _pool.sampleRandom(
        jlptLevel: _preferences.jlptLevel,
        types: _preferences.enabledTypes,
        excludeIds: _recentIds.toSet(),
      );
      if (sampled != null) eligible = [sampled];
    }

    _poolEmpty = eligible.isEmpty;

    if (eligible.isEmpty) {
      final empty = await _withPresentation(_emptyPoolCard());
      if (advance) {
        _current = empty;
        await _persistLockScreenCard(empty, queueItems: const []);
      }
      return empty;
    }

    final window = _antiRepeatWindow(eligible.length);
    final candidates = eligible.where((item) {
      if (_recentIds.isEmpty) return true;
      return !_recentIds.contains(item.id);
    }).toList();

    var pickFrom = candidates.isNotEmpty ? candidates : eligible;
    var selected = pickFrom[_random.nextInt(pickFrom.length)];

    // If cache keeps repeating, pull fresh from JMdict.
    if (_recentIds.contains(selected.id) && _dictionary.isReady) {
      final fresh = await _pool.sampleRandom(
        jlptLevel: _preferences.jlptLevel,
        types: _preferences.enabledTypes,
        excludeIds: _recentIds.toSet(),
      );
      if (fresh != null) selected = fresh;
    }

    final resolved = await _withPresentation(selected);

    if (advance) {
      _current = resolved;
      _recentIds.add(resolved.id);
      while (_recentIds.length > window) {
        _recentIds.removeAt(0);
      }
      await _saveRecentIds();
      await _preferences.setLastItemId(resolved.id);
      await _persistLockScreenCard(resolved, queueItems: eligible);
      AppLogger.d(
        'Learning',
        'Selected ${resolved.id} (${resolved.expression}) pool=${eligible.length}',
      );
    }

    return resolved;
  }

  Future<JapaneseLearningItem?> syncFromLockScreenPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(lockScreenCardPrefKey);
    if (raw == null) return _current;
    try {
      final item = JapaneseLearningItem.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
      _current = item;
      if (item.id != 'pool_empty' && !_recentIds.contains(item.id)) {
        _recentIds.add(item.id);
        final window = _antiRepeatWindow(_eligible().length.clamp(1, 9999));
        while (_recentIds.length > window) {
          _recentIds.removeAt(0);
        }
        await _saveRecentIds();
      }
      return item;
    } catch (e, st) {
      AppLogger.e('Learning', e, st);
      return _current;
    }
  }

  Future<JapaneseLearningItem> ensureCurrent() async {
    if (_current != null && !_poolEmpty) {
      await _persistLockScreenCard(_current!, queueItems: _eligible());
      return _current!;
    }
    return nextCard();
  }

  Future<JapaneseLearningItem> resolve(JapaneseLearningItem item) async {
    if (item.enrichedFromDictionary ||
        item.type == LearningItemType.hiragana ||
        item.type == LearningItemType.katakana) {
      return _withPresentation(item);
    }

    if (_dictionary.isReady) {
      final hits = await _dictionary.lookupExact(item.expression);
      if (hits.isNotEmpty) {
        final hit = hits.first;
        final enriched = item.copyWith(
          reading: item.reading ?? (hit.readings.isNotEmpty ? hit.readings.first : null),
          meanings: hit.meanings.isNotEmpty ? hit.meanings : item.meanings,
          enrichedFromDictionary: true,
        );
        return _withPresentation(enriched);
      }
    }

    return _withPresentation(item);
  }

  Future<JapaneseLearningItem> _withPresentation(
    JapaneseLearningItem item,
  ) async {
    final romanization = _romanization.resolve(
      expression: item.expression,
      reading: item.reading,
    );
    final focusRomanization =
        item.focusRomanization ??
        (item.focusCharacter == null
            ? null
            : _romanization.fromReading(item.focusCharacter));

    return item.copyWith(
      romanization: romanization,
      focusRomanization: focusRomanization,
    );
  }

  Future<void> _persistLockScreenCard(
    JapaneseLearningItem item, {
    required List<JapaneseLearningItem> queueItems,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(lockScreenCardPrefKey, jsonEncode(item.toJson()));
    await prefs.setBool(
      lockScreenEnabledPrefKey,
      _preferences.learningCardsEnabled,
    );

    if (queueItems.isEmpty || item.id == 'pool_empty') {
      await prefs.setString(lockScreenQueuePrefKey, jsonEncode([item.toJson()]));
      await prefs.setInt(lockScreenIndexPrefKey, 0);
      return;
    }

    final queue = <Map<String, dynamic>>[];
    final seen = <String>{item.id};

    Future<void> addToQueue(JapaneseLearningItem candidate) async {
      if (seen.contains(candidate.id)) return;
      final prepared = candidate.id == item.id
          ? item
          : await _withPresentation(candidate);
      queue.add(prepared.toJson());
      seen.add(candidate.id);
    }

    await addToQueue(item);

    final pool = List<JapaneseLearningItem>.from(queueItems)..shuffle(_random);
    for (final candidate in pool) {
      if (queue.length >= min(40, queueItems.length)) break;
      await addToQueue(candidate);
    }

    await prefs.setString(lockScreenQueuePrefKey, jsonEncode(queue));
    await prefs.setInt(lockScreenIndexPrefKey, 0);
  }

  Future<void> _loadRecentIds() async {
    _recentIds
      ..clear()
      ..addAll(_preferences.recentItemIds);
  }

  Future<void> _saveRecentIds() async {
    await _preferences.setRecentItemIds(_recentIds);
  }

  Future<void> syncLockScreenEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(lockScreenEnabledPrefKey, enabled);
    if (_current != null) {
      await _persistLockScreenCard(_current!, queueItems: _eligible());
    }
  }

  List<JapaneseLearningItem> upcomingItems({int count = 5}) {
    return _eligible().take(count).toList();
  }
}
