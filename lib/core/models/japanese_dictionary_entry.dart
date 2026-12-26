/// App-level dictionary entry, independent of jmdict_fast types.
class JapaneseDictionaryEntry {
  const JapaneseDictionaryEntry({
    required this.id,
    required this.expression,
    required this.readings,
    required this.meanings,
    this.partOfSpeech = const [],
  });

  final String id;
  final String expression;
  final List<String> readings;
  final List<String> meanings;
  final List<String> partOfSpeech;

  String? get primaryReading => readings.isEmpty ? null : readings.first;

  String get primaryMeaning => meanings.isEmpty ? '' : meanings.first;
}
