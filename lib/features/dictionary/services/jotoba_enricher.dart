import 'package:akari/core/models/japanese_dictionary_entry.dart';
import 'package:akari/core/models/japanese_enrichment.dart';
import 'package:akari/core/models/japanese_learning_item.dart';
import 'package:akari/core/utils/app_logger.dart';
import 'package:akari/features/dictionary/data/jotoba_api_client.dart';
import 'package:akari/features/dictionary/data/jotoba_models.dart';
import 'package:akari/features/dictionary/services/japanese_dictionary_enricher.dart';

/// In-memory cache for Jotoba enrichment results.
class EnrichmentCache {
  final _cache = <String, _CacheEntry>{};

  static const maxEntries = 128;
  static const ttl = Duration(hours: 12);

  JapaneseEnrichment? get(String key) {
    final entry = _cache[key];
    if (entry == null) return null;
    if (DateTime.now().difference(entry.at) > ttl) {
      _cache.remove(key);
      return null;
    }
    return entry.value;
  }

  void put(String key, JapaneseEnrichment value) {
    if (_cache.length >= maxEntries) {
      _cache.remove(_cache.keys.first);
    }
    _cache[key] = _CacheEntry(value, DateTime.now());
  }
}

class _CacheEntry {
  _CacheEntry(this.value, this.at);
  final JapaneseEnrichment value;
  final DateTime at;
}

class JotobaEnricher implements JapaneseDictionaryEnricher {
  JotobaEnricher({JotobaApiClient? client, EnrichmentCache? cache})
    : _client = client ?? JotobaApiClient(),
      _cache = cache ?? EnrichmentCache();

  final JotobaApiClient _client;
  final EnrichmentCache _cache;

  String? lastError;

  @override
  Future<JapaneseEnrichment?> enrichForItem(JapaneseLearningItem item) async {
    final key = 'item:${item.id}';
    final cached = _cache.get(key);
    if (cached != null) return cached;

    try {
      lastError = null;
      final enrichment = switch (item.type) {
        LearningItemType.kanji => await _enrichKanji(item.expression),
        _ => await _enrichWord(item.expression, item.reading),
      };
      if (enrichment != null && !enrichment.isEmpty) {
        _cache.put(key, enrichment);
      }
      return enrichment;
    } on JotobaApiException catch (e) {
      lastError = e.message;
      AppLogger.d('Jotoba', 'enrich failed: ${e.message}');
      return null;
    } catch (e, st) {
      lastError = e.toString();
      AppLogger.e('Jotoba', e, st);
      return null;
    }
  }

  @override
  Future<JapaneseEnrichment?> enrichForEntry(
    JapaneseDictionaryEntry entry,
  ) async {
    final key = 'entry:${entry.id}';
    final cached = _cache.get(key);
    if (cached != null) return cached;

    try {
      lastError = null;
      final enrichment = await _enrichWord(
        entry.expression,
        entry.primaryReading,
      );
      if (enrichment != null && !enrichment.isEmpty) {
        _cache.put(key, enrichment);
      }
      return enrichment;
    } on JotobaApiException catch (e) {
      lastError = e.message;
      return null;
    } catch (e, st) {
      lastError = e.toString();
      AppLogger.e('Jotoba', e, st);
      return null;
    }
  }

  Future<JapaneseEnrichment?> _enrichWord(
    String expression,
    String? reading,
  ) async {
    final wordResponse = await _client.searchWords(expression);
    final word = _pickBestWord(wordResponse.words, expression, reading);
    final sentences = await _client.searchSentences(expression);

    if (word == null && sentences.isEmpty) return null;

    return JapaneseEnrichment(
      additionalMeanings: _extraMeanings(word?.meanings ?? const []),
      partsOfSpeech: word?.partsOfSpeech ?? const [],
      examples: sentences.take(3).toList(),
      additionalReadings: word?.reading != null ? [word!.reading!] : const [],
    );
  }

  Future<JapaneseEnrichment?> _enrichKanji(String kanji) async {
    final response = await _client.searchKanji(kanji);
    final match = response.kanji.cast<JotobaKanjiResult?>().firstWhere(
      (k) => k?.kanji == kanji,
      orElse: () => response.kanji.isNotEmpty ? response.kanji.first : null,
    );
    if (match == null) return null;

    return JapaneseEnrichment(
      additionalMeanings: match.meanings,
      onyomi: match.onyomi,
      kunyomi: match.kunyomi,
      strokeCount: match.strokeCount,
      grade: match.grade,
      jlptLevel: match.jlptLevel,
    );
  }

  JotobaWordResult? _pickBestWord(
    List<JotobaWordResult> words,
    String expression,
    String? reading,
  ) {
    if (words.isEmpty) return null;
    for (final w in words) {
      if (w.kanji == expression) return w;
    }
    if (reading != null) {
      for (final w in words) {
        if (w.reading == reading) return w;
      }
    }
    return words.first;
  }

  List<String> _extraMeanings(List<String> jotobaMeanings) {
    return jotobaMeanings;
  }

  void dispose() => _client.dispose();
}
