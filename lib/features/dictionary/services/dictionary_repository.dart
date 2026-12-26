import 'package:akari/core/models/japanese_enrichment.dart';
import 'package:akari/core/models/japanese_learning_item.dart';
import 'package:akari/core/models/network_status.dart';
import 'package:akari/core/models/unified_japanese_entry.dart';
import 'package:akari/core/services/network_status_service.dart';
import 'package:akari/features/dictionary/services/japanese_dictionary_enricher.dart';
import 'package:akari/features/dictionary/services/jotoba_enricher.dart';

/// Merges curriculum/local data with optional Jotoba enrichment.
class DictionaryRepository {
  DictionaryRepository({
    required JapaneseDictionaryEnricher enricher,
    NetworkStatusService? networkStatus,
  }) : _enricher = enricher,
       _networkStatus = networkStatus ?? NetworkStatusService();

  final JapaneseDictionaryEnricher _enricher;
  final NetworkStatusService _networkStatus;

  NetworkStatus networkStatus = NetworkStatus.unknown;
  String? enricherLastError;

  /// Instant local view — never waits on network.
  UnifiedJapaneseEntry fromItem(JapaneseLearningItem item) {
    return UnifiedJapaneseEntry(
      expression: item.expression,
      reading: item.reading,
      romanization: item.romanization,
      meanings: item.meanings,
      jlptLevel: item.jlptLevel,
      type: item.type,
    );
  }

  /// Loads enrichment asynchronously; invokes [onUpdated] when finished.
  Future<UnifiedJapaneseEntry> enrichItem(
    JapaneseLearningItem item, {
    required bool enrichmentEnabled,
    void Function(UnifiedJapaneseEntry updated)? onUpdated,
  }) async {
    var entry = fromItem(item);
    if (!enrichmentEnabled) return entry;

    networkStatus = await _networkStatus.check();
    if (networkStatus != NetworkStatus.online) {
      enricherLastError = 'Offline';
      return entry;
    }

    entry = entry.copyWith(enrichmentLoading: true);
    onUpdated?.call(entry);

    final enrichment = await _enricher.enrichForItem(item);
    if (_enricher is JotobaEnricher) {
      enricherLastError = _enricher.lastError;
    }

    if (enrichment == null || enrichment.isEmpty) {
      return entry.copyWith(
        enrichmentLoading: false,
        enrichmentError: enricherLastError ?? 'More details unavailable',
        clearEnrichmentError: enricherLastError == null,
      );
    }

    final merged = merge(entry, enrichment);
    onUpdated?.call(merged);
    return merged;
  }

  Future<NetworkStatus> checkNetwork() async {
    networkStatus = await _networkStatus.check();
    return networkStatus;
  }

  static UnifiedJapaneseEntry merge(
    UnifiedJapaneseEntry base,
    JapaneseEnrichment enrichment,
  ) {
    final meanings = <String>[...base.meanings];
    for (final m in enrichment.additionalMeanings) {
      if (!meanings.contains(m)) meanings.add(m);
    }

    return base.copyWith(
      meanings: meanings,
      partsOfSpeech: enrichment.partsOfSpeech.isNotEmpty
          ? enrichment.partsOfSpeech
          : base.partsOfSpeech,
      examples: enrichment.examples.isNotEmpty
          ? enrichment.examples
          : base.examples,
      onyomi: enrichment.onyomi.isNotEmpty ? enrichment.onyomi : base.onyomi,
      kunyomi: enrichment.kunyomi.isNotEmpty
          ? enrichment.kunyomi
          : base.kunyomi,
      strokeCount: enrichment.strokeCount ?? base.strokeCount,
      grade: enrichment.grade ?? base.grade,
      jlptLevel: enrichment.jlptLevel ?? base.jlptLevel,
      hasOnlineEnrichment: !enrichment.isEmpty,
      enrichmentLoading: false,
      clearEnrichmentError: true,
    );
  }
}
