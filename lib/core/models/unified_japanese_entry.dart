import 'package:akari/core/models/example_sentence.dart';
import 'package:akari/core/models/japanese_learning_item.dart';

/// Merged local + online dictionary view for detail UI.
class UnifiedJapaneseEntry {
  const UnifiedJapaneseEntry({
    required this.expression,
    required this.meanings,
    this.reading,
    this.romanization,
    this.partsOfSpeech = const [],
    this.examples = const [],
    this.onyomi = const [],
    this.kunyomi = const [],
    this.strokeCount,
    this.grade,
    this.jlptLevel,
    this.type = LearningItemType.vocabulary,
    this.hasOnlineEnrichment = false,
    this.enrichmentLoading = false,
    this.enrichmentError,
  });

  final String expression;
  final String? reading;
  final String? romanization;
  final List<String> meanings;
  final List<String> partsOfSpeech;
  final List<ExampleSentence> examples;
  final List<String> onyomi;
  final List<String> kunyomi;
  final int? strokeCount;
  final int? grade;
  final String? jlptLevel;
  final LearningItemType type;
  final bool hasOnlineEnrichment;
  final bool enrichmentLoading;
  final String? enrichmentError;

  String get primaryMeaning => meanings.isEmpty ? '' : meanings.first;

  UnifiedJapaneseEntry copyWith({
    String? expression,
    String? reading,
    String? romanization,
    List<String>? meanings,
    List<String>? partsOfSpeech,
    List<ExampleSentence>? examples,
    List<String>? onyomi,
    List<String>? kunyomi,
    int? strokeCount,
    int? grade,
    String? jlptLevel,
    LearningItemType? type,
    bool? hasOnlineEnrichment,
    bool? enrichmentLoading,
    String? enrichmentError,
    bool clearEnrichmentError = false,
  }) {
    return UnifiedJapaneseEntry(
      expression: expression ?? this.expression,
      reading: reading ?? this.reading,
      romanization: romanization ?? this.romanization,
      meanings: meanings ?? this.meanings,
      partsOfSpeech: partsOfSpeech ?? this.partsOfSpeech,
      examples: examples ?? this.examples,
      onyomi: onyomi ?? this.onyomi,
      kunyomi: kunyomi ?? this.kunyomi,
      strokeCount: strokeCount ?? this.strokeCount,
      grade: grade ?? this.grade,
      jlptLevel: jlptLevel ?? this.jlptLevel,
      type: type ?? this.type,
      hasOnlineEnrichment: hasOnlineEnrichment ?? this.hasOnlineEnrichment,
      enrichmentLoading: enrichmentLoading ?? this.enrichmentLoading,
      enrichmentError: clearEnrichmentError
          ? null
          : (enrichmentError ?? this.enrichmentError),
    );
  }
}
