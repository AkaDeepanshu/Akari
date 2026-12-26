import 'package:akari/core/models/japanese_dictionary_entry.dart';
import 'package:akari/core/models/japanese_enrichment.dart';
import 'package:akari/core/models/japanese_learning_item.dart';

/// Online enrichment source — UI must not call HTTP directly.
abstract class JapaneseDictionaryEnricher {
  Future<JapaneseEnrichment?> enrichForItem(JapaneseLearningItem item);

  Future<JapaneseEnrichment?> enrichForEntry(JapaneseDictionaryEntry entry);
}
