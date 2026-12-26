import 'package:akari/core/models/japanese_learning_item.dart';

/// Beginner-facing card fields derived from curriculum/dictionary data.
///
/// Full meanings stay on [JapaneseLearningItem]; this only chooses what the
/// compact card should emphasize.
class CardPresentation {
  const CardPresentation({
    required this.primaryMeaning,
    required this.expression,
    required this.jlptLevel,
    required this.typeLabel,
    this.secondaryMeaning,
    this.reading,
    this.romanization,
    this.focusCharacter,
    this.focusRomanization,
    this.allMeanings = const [],
  });

  final String primaryMeaning;
  final String? secondaryMeaning;
  final String expression;
  final String? reading;
  final String? romanization;
  final String? focusCharacter;
  final String? focusRomanization;
  final String jlptLevel;
  final String typeLabel;
  final List<String> allMeanings;

  String get metaLine => '$jlptLevel · $typeLabel';
}

class CardPresentationFormatter {
  const CardPresentationFormatter();

  CardPresentation format(JapaneseLearningItem item) {
    final primary = _primaryMeaning(item.meanings);
    final secondary = _secondaryMeaning(item.meanings, primary);

    return CardPresentation(
      primaryMeaning: primary,
      secondaryMeaning: secondary,
      expression: item.expression,
      reading: _displayReading(item),
      romanization: item.romanization,
      focusCharacter: item.focusCharacter,
      focusRomanization: item.focusRomanization,
      jlptLevel: item.jlptLevel,
      typeLabel: item.typeLabel,
      allMeanings: item.meanings,
    );
  }

  String _primaryMeaning(List<String> meanings) {
    if (meanings.isEmpty) return '';
    final raw = meanings.first.trim();
    // Prefer a single concise gloss before "·" or ";" lists.
    final concise = raw.split(RegExp(r'[;,]')).first.trim();
    return _headlineCase(concise);
  }

  String? _secondaryMeaning(List<String> meanings, String primary) {
    if (meanings.length < 2) return null;
    final next = meanings[1].trim();
    if (next.isEmpty) return null;
    final normalizedPrimary = primary.toLowerCase();
    if (next.toLowerCase() == normalizedPrimary) return null;
    return next;
  }

  String? _displayReading(JapaneseLearningItem item) {
    final reading = item.reading?.trim();
    if (reading == null || reading.isEmpty) return null;
    // If reading is already latin romaji, the romanization line covers it.
    if (item.romanization != null &&
        reading.toLowerCase() == item.romanization!.toLowerCase()) {
      return null;
    }
    return reading;
  }

  String _headlineCase(String value) {
    if (value.isEmpty) return value;
    if (value.toLowerCase().startsWith('to ')) {
      return value.toLowerCase();
    }
    return value[0].toUpperCase() + value.substring(1);
  }
}
