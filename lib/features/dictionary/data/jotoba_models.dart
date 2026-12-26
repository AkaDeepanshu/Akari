import 'package:akari/core/models/example_sentence.dart';

class JotobaWordResult {
  const JotobaWordResult({
    this.kanji,
    this.reading,
    required this.meanings,
    this.partsOfSpeech = const [],
    this.examples = const [],
  });

  final String? kanji;
  final String? reading;
  final List<String> meanings;
  final List<String> partsOfSpeech;
  final List<ExampleSentence> examples;
}

class JotobaKanjiResult {
  const JotobaKanjiResult({
    required this.kanji,
    required this.meanings,
    this.onyomi = const [],
    this.kunyomi = const [],
    this.strokeCount,
    this.grade,
    this.jlptLevel,
  });

  final String kanji;
  final List<String> meanings;
  final List<String> onyomi;
  final List<String> kunyomi;
  final int? strokeCount;
  final int? grade;
  final String? jlptLevel;
}

class JotobaSearchResponse {
  const JotobaSearchResponse({
    this.words = const [],
    this.kanji = const [],
    this.sentences = const [],
  });

  final List<JotobaWordResult> words;
  final List<JotobaKanjiResult> kanji;
  final List<ExampleSentence> sentences;
}
