enum LearningItemType {
  kanji,
  vocabulary,
  hiragana,
  katakana;

  static LearningItemType fromJson(String value) {
    return LearningItemType.values.firstWhere(
      (e) => e.name == value,
      orElse: () => LearningItemType.vocabulary,
    );
  }

  String get label {
    switch (this) {
      case LearningItemType.kanji:
        return 'Kanji';
      case LearningItemType.vocabulary:
        return 'Vocabulary';
      case LearningItemType.hiragana:
        return 'Hiragana';
      case LearningItemType.katakana:
        return 'Katakana';
    }
  }
}

/// Curriculum + display-ready learning item.
///
/// V2 may add audio, pitch accent, examples, frequency, and source metadata
/// without breaking this shape — prefer additive optional fields later.
class JapaneseLearningItem {
  const JapaneseLearningItem({
    required this.id,
    required this.expression,
    required this.meanings,
    required this.type,
    required this.jlptLevel,
    this.reading,
    this.romanization,
    this.focusCharacter,
    this.focusRomanization,
    this.enrichedFromDictionary = false,
  });

  final String id;
  final String expression;
  final String? reading;
  final String? romanization;
  final String? focusCharacter;
  final String? focusRomanization;
  final List<String> meanings;
  final LearningItemType type;
  final String jlptLevel;
  final bool enrichedFromDictionary;

  String get primaryMeaning => meanings.isEmpty ? '' : meanings.first;

  String get meaningsLine => meanings.join(' · ');

  String get typeLabel => type.label;

  JapaneseLearningItem copyWith({
    String? id,
    String? expression,
    String? reading,
    String? romanization,
    String? focusCharacter,
    String? focusRomanization,
    List<String>? meanings,
    LearningItemType? type,
    String? jlptLevel,
    bool? enrichedFromDictionary,
  }) {
    return JapaneseLearningItem(
      id: id ?? this.id,
      expression: expression ?? this.expression,
      reading: reading ?? this.reading,
      romanization: romanization ?? this.romanization,
      focusCharacter: focusCharacter ?? this.focusCharacter,
      focusRomanization: focusRomanization ?? this.focusRomanization,
      meanings: meanings ?? this.meanings,
      type: type ?? this.type,
      jlptLevel: jlptLevel ?? this.jlptLevel,
      enrichedFromDictionary:
          enrichedFromDictionary ?? this.enrichedFromDictionary,
    );
  }

  factory JapaneseLearningItem.fromJson(Map<String, dynamic> json) {
    final rawMeanings = json['meanings'];
    final meanings = rawMeanings is List
        ? rawMeanings.map((e) => e.toString()).toList()
        : <String>[];

    return JapaneseLearningItem(
      id: json['id'] as String,
      expression: json['expression'] as String,
      reading: json['reading'] as String?,
      romanization: json['romanization'] as String?,
      focusCharacter: json['focusCharacter'] as String?,
      focusRomanization: json['focusRomanization'] as String?,
      meanings: meanings,
      type: LearningItemType.fromJson(json['type'] as String? ?? 'vocabulary'),
      jlptLevel: json['jlptLevel'] as String? ?? 'N5',
      enrichedFromDictionary: json['enrichedFromDictionary'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'expression': expression,
    'reading': reading,
    'romanization': romanization,
    'focusCharacter': focusCharacter,
    'focusRomanization': focusRomanization,
    'meanings': meanings,
    'type': type.name,
    'jlptLevel': jlptLevel,
    'enrichedFromDictionary': enrichedFromDictionary,
  };
}
