import 'package:akari/core/models/japanese_enrichment.dart';
import 'package:akari/core/models/japanese_learning_item.dart';
import 'package:akari/core/models/unified_japanese_entry.dart';
import 'package:akari/features/dictionary/data/jotoba_api_client.dart';
import 'package:akari/features/dictionary/services/dictionary_repository.dart';
import 'package:akari/features/learning/services/pronunciation_helper.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('JotobaApiClient parsing', () {
    test('parses word search response', () {
      const json = {
        'words': [
          {
            'reading': {'kanji': '食べる', 'kana': 'たべる'},
            'senses': [
              {
                'glosses': ['to eat'],
                'pos': [
                  {'Verb': 'Ichidan'},
                ],
              },
            ],
          },
        ],
      };

      final client = JotobaApiClient();
      final response = client.searchWordsFromJson(json);
      expect(response.words, hasLength(1));
      expect(response.words.first.kanji, '食べる');
      expect(response.words.first.reading, 'たべる');
      expect(response.words.first.meanings, contains('to eat'));
      expect(response.words.first.partsOfSpeech, contains('Verb'));
    });

    test('parses kanji search response', () {
      const json = {
        'kanji': [
          {
            'literal': '学',
            'meanings': ['study', 'learning'],
            'onyomi': ['ガク'],
            'kunyomi': ['まな.ぶ'],
            'stroke_count': 8,
            'grade': 1,
            'jlpt': 5,
          },
        ],
      };

      final client = JotobaApiClient();
      final response = client.searchKanjiFromJson(json);
      expect(response.kanji, hasLength(1));
      expect(response.kanji.first.kanji, '学');
      expect(response.kanji.first.jlptLevel, 'N5');
      expect(response.kanji.first.strokeCount, 8);
    });

    test('handles malformed response safely', () {
      final client = JotobaApiClient();
      final response = client.searchWordsFromJson({'words': 'bad'});
      expect(response.words, isEmpty);
    });
  });

  group('DictionaryRepository merge', () {
    test('merges JMdict base with Jotoba enrichment', () {
      const base = UnifiedJapaneseEntry(
        expression: '食べる',
        reading: 'たべる',
        meanings: ['to eat'],
      );
      const enrichment = JapaneseEnrichment(
        additionalMeanings: ['to consume'],
        partsOfSpeech: ['Verb'],
      );

      final merged = DictionaryRepository.merge(base, enrichment);
      expect(merged.meanings, containsAll(['to eat', 'to consume']));
      expect(merged.partsOfSpeech, contains('Verb'));
      expect(merged.hasOnlineEnrichment, isTrue);
    });

    test('keeps base when enrichment is empty', () {
      const base = UnifiedJapaneseEntry(
        expression: '食べる',
        meanings: ['to eat'],
      );
      final merged = DictionaryRepository.merge(
        base,
        const JapaneseEnrichment(),
      );
      expect(merged.meanings, ['to eat']);
      expect(merged.hasOnlineEnrichment, isFalse);
    });
  });

  group('PronunciationHelper', () {
    test('speaks reading for kanji cards', () {
      const item = JapaneseLearningItem(
        id: '1',
        expression: '学',
        reading: 'がく',
        meanings: ['study'],
        type: LearningItemType.kanji,
        jlptLevel: 'N5',
      );
      expect(PronunciationHelper.speakTextForItem(item), 'がく');
    });

    test('speaks expression for vocabulary', () {
      const item = JapaneseLearningItem(
        id: '2',
        expression: '食べる',
        reading: 'たべる',
        meanings: ['to eat'],
        type: LearningItemType.vocabulary,
        jlptLevel: 'N5',
      );
      expect(PronunciationHelper.speakTextForItem(item), '食べる');
    });
  });
}
