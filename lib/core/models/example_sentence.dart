class ExampleSentence {
  const ExampleSentence({
    required this.japanese,
    required this.english,
    this.furigana,
  });

  final String japanese;
  final String english;
  final String? furigana;
}
