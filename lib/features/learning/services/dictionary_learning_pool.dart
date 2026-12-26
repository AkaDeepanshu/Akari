import 'dart:math';

import 'package:flutter/foundation.dart';

import 'package:akari/core/models/japanese_learning_item.dart';
import 'package:akari/core/models/jlpt_level.dart';
import 'package:akari/core/utils/app_logger.dart';
import 'package:akari/features/learning/services/japanese_dictionary.dart';
import 'package:akari/features/learning/services/jmdict_entry_mapper.dart';
import 'package:akari/features/learning/services/learning_pool_stats.dart';

/// Builds the learning pool from JMdict (thousands of words) + optional kana seeds.
class DictionaryLearningPool {
  DictionaryLearningPool({
    required JapaneseDictionary dictionary,
    Random? random,
  }) : _dictionary = dictionary,
       _random = random ?? Random();

  final JapaneseDictionary _dictionary;
  final Random _random;

  List<JapaneseLearningItem> _kanaSeeds = const [];
  List<JapaneseLearningItem> _cachedEligible = const [];
  String _cacheKey = '';
  int _entryCount = 0;
  bool _warming = false;

  int get entryCount => _entryCount;
  bool get isReady => _dictionary.isReady && _entryCount > 0;

  void setKanaSeeds(List<JapaneseLearningItem> seeds) {
    _kanaSeeds = seeds;
  }

  Future<void> initialize() async {
    if (!_dictionary.isReady) return;
    _entryCount = await _dictionary.entryCount();
    AppLogger.d('DictPool', 'JMdict entry count: $_entryCount');
  }

  /// Background scan — caches up to [maxItems] learner-friendly entries.
  Future<void> warmCache({
    required String jlptLevel,
    required Set<LearningItemType> types,
    int maxItems = 1500,
  }) async {
    if (!_dictionary.isReady || _entryCount == 0) return;
    final key = '$jlptLevel:${types.map((e) => e.name).join(',')}';
    if (_cacheKey == key && _cachedEligible.length >= 200) return;
    if (_warming) return;

    _warming = true;
    _cacheKey = key;
    final collected = <JapaneseLearningItem>[];
    final seen = <String>{};

    void tryAdd(JapaneseLearningItem? item) {
      if (item == null || seen.contains(item.id)) return;
      if (!types.contains(item.type)) return;
      if (!JlptLevel.includes(jlptLevel, item.jlptLevel)) return;
      seen.add(item.id);
      collected.add(item);
    }

    for (final seed in _kanaSeeds) {
      if (collected.length >= maxItems) break;
      tryAdd(seed);
    }

    const batchSize = 400;
    var start = 0;
    while (collected.length < maxItems && start < _entryCount) {
      final batch = await _dictionary.iterEntries(
        start: start,
        count: min(batchSize, _entryCount - start),
      );
      start += batchSize;
      for (final entry in batch) {
        if (collected.length >= maxItems) break;
        tryAdd(JmdictEntryMapper.toLearningItem(entry));
      }
    }

    // Random probe pass for variety beyond sequential scan.
    var probes = 0;
    while (collected.length < maxItems && probes < maxItems * 3) {
      probes++;
      final index = _random.nextInt(_entryCount);
      final entry = await _dictionary.getByIndex(index);
      if (entry == null) continue;
      tryAdd(JmdictEntryMapper.toLearningItem(entry));
    }

    _cachedEligible = collected;
    _warming = false;
    AppLogger.d(
      'DictPool',
      'Warmed cache: ${collected.length} items for $jlptLevel',
    );
  }

  List<JapaneseLearningItem> eligible({
    required String jlptLevel,
    required Set<LearningItemType> types,
  }) {
    final key = '$jlptLevel:${types.map((e) => e.name).join(',')}';
    if (_cacheKey == key && _cachedEligible.isNotEmpty) {
      return _cachedEligible
          .where(
            (item) =>
                types.contains(item.type) &&
                JlptLevel.includes(jlptLevel, item.jlptLevel),
          )
          .toList();
    }

    return [
      ..._kanaSeeds.where(
        (item) =>
            types.contains(item.type) &&
            JlptLevel.includes(jlptLevel, item.jlptLevel),
      ),
    ];
  }

  /// Random sample directly from JMdict when cache is cold or exhausted.
  Future<JapaneseLearningItem?> sampleRandom({
    required String jlptLevel,
    required Set<LearningItemType> types,
    Set<String> excludeIds = const {},
    int maxAttempts = 40,
  }) async {
    if (!_dictionary.isReady || _entryCount == 0) return null;

    for (var i = 0; i < maxAttempts; i++) {
      final index = _random.nextInt(_entryCount);
      final entry = await _dictionary.getByIndex(index);
      if (entry == null) continue;
      final item = JmdictEntryMapper.toLearningItem(entry);
      if (item == null) continue;
      if (!types.contains(item.type)) continue;
      if (!JlptLevel.includes(jlptLevel, item.jlptLevel)) continue;
      if (excludeIds.contains(item.id)) continue;
      return item;
    }
    return null;
  }

  LearningPoolStats stats({
    required String jlptLevel,
    required Set<LearningItemType> types,
  }) {
    final items = eligible(jlptLevel: jlptLevel, types: types);
    final byType = <LearningItemType, int>{};
    final byLevel = <String, int>{};
    for (final item in items) {
      byType[item.type] = (byType[item.type] ?? 0) + 1;
      byLevel[item.jlptLevel] = (byLevel[item.jlptLevel] ?? 0) + 1;
    }

    final label = isReady
        ? 'JMdict · ${items.length} cached · $_entryCount total entries'
        : 'JMdict loading…';

    return LearningPoolStats(
      totalEligible: items.length,
      byType: byType,
      byLevel: byLevel,
      isEmpty: items.isEmpty && !isReady,
      sourceLabel: label,
    );
  }

  void invalidateCache() {
    _cachedEligible = const [];
    _cacheKey = '';
  }

  @visibleForTesting
  void seedCache(
    List<JapaneseLearningItem> items, {
    required String jlptLevel,
    required Set<LearningItemType> types,
    int entryCount = 1000,
  }) {
    _cacheKey = '$jlptLevel:${types.map((e) => e.name).join(',')}';
    _cachedEligible = items;
    _entryCount = entryCount;
  }
}
