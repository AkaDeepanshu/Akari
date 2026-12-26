import 'package:akari/core/models/example_sentence.dart';

/// Online enrichment layer — optional fields from Jotoba.
class JapaneseEnrichment {
  const JapaneseEnrichment({
    this.additionalMeanings = const [],
    this.partsOfSpeech = const [],
    this.examples = const [],
    this.onyomi = const [],
    this.kunyomi = const [],
    this.strokeCount,
    this.grade,
    this.jlptLevel,
    this.additionalReadings = const [],
  });

  final List<String> additionalMeanings;
  final List<String> partsOfSpeech;
  final List<ExampleSentence> examples;
  final List<String> onyomi;
  final List<String> kunyomi;
  final int? strokeCount;
  final int? grade;
  final String? jlptLevel;
  final List<String> additionalReadings;

  bool get isEmpty =>
      additionalMeanings.isEmpty &&
      partsOfSpeech.isEmpty &&
      examples.isEmpty &&
      onyomi.isEmpty &&
      kunyomi.isEmpty &&
      strokeCount == null &&
      grade == null &&
      jlptLevel == null &&
      additionalReadings.isEmpty;
}
