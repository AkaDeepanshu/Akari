import 'package:akari/core/models/japanese_learning_item.dart';

/// Chooses the Japanese text to speak for each card type.
abstract final class PronunciationHelper {
  static String speakTextForItem(JapaneseLearningItem item) {
    switch (item.type) {
      case LearningItemType.kanji:
        // Speak the reading being taught, not an arbitrary on/kun reading.
        return item.reading ?? item.expression;
      case LearningItemType.vocabulary:
      case LearningItemType.hiragana:
      case LearningItemType.katakana:
        return item.expression;
    }
  }
}
