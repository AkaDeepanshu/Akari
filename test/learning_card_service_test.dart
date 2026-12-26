import 'package:akari/core/models/jlpt_level.dart';
import 'package:akari/core/models/japanese_dictionary_entry.dart';
import 'package:akari/core/models/japanese_learning_item.dart';
import 'package:akari/core/services/preferences_service.dart';
import 'package:akari/features/learning/data/curriculum_repository.dart';
import 'package:akari/features/learning/services/card_presentation_formatter.dart';
import 'package:akari/features/learning/services/dictionary_learning_pool.dart';
import 'package:akari/features/learning/services/japanese_dictionary.dart';
import 'package:akari/features/learning/services/learning_card_service.dart';
import 'package:akari/features/learning/services/romanization_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jmdict_fast/jmdict_fast.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('JapaneseLearningItem', () {
    test('parses curriculum json', () {
      final item = JapaneseLearningItem.fromJson({
        'id': 'vocab_taberu',
        'expression': '食べる',
        'reading': 'たべる',
        'meanings': ['to eat'],
        'type': 'vocabulary',
        'jlptLevel': 'N5',
      });

      expect(item.id, 'vocab_taberu');
      expect(item.expression, '食べる');
      expect(item.reading, 'たべる');
      expect(item.primaryMeaning, 'to eat');
      expect(item.type, LearningItemType.vocabulary);
      expect(item.typeLabel, 'Vocabulary');
    });
  });

  group('RomanizationService', () {
    const service = RomanizationService();

    test('romanizes hiragana vocabulary', () {
      expect(service.fromReading('たべる'), 'taberu');
      expect(service.fromReading('がくせい'), 'gakusei');
    });

    test('romanizes katakana', () {
      expect(service.fromReading('ホテル'), 'hoteru');
      expect(service.fromReading('コンビニ'), 'konbini');
    });

    test('handles kanji reading separators and okurigana dots', () {
      expect(service.fromReading('ショク / た.べる'), 'shoku / taberu');
    });

    test('passes through existing latin readings', () {
      expect(service.resolve(expression: 'いぬ', reading: 'inu'), 'inu');
    });
  });

  group('CardPresentationFormatter', () {
    const formatter = CardPresentationFormatter();

    test('puts English meaning first and keeps romaji', () {
      final presentation = formatter.format(
        const JapaneseLearningItem(
          id: 'kanji_gaku',
          expression: '学',
          reading: 'がく',
          romanization: 'gaku',
          meanings: ['study', 'learning', 'scholarship'],
          type: LearningItemType.kanji,
          jlptLevel: 'N5',
        ),
      );

      expect(presentation.primaryMeaning, 'Study');
      expect(presentation.expression, '学');
      expect(presentation.reading, 'がく');
      expect(presentation.romanization, 'gaku');
      expect(presentation.metaLine, 'N5 · Kanji');
      expect(presentation.allMeanings, hasLength(3));
    });

    test('keeps "to …" verb glosses lowercase', () {
      final presentation = formatter.format(
        const JapaneseLearningItem(
          id: 'v',
          expression: '食べる',
          reading: 'たべる',
          romanization: 'taberu',
          meanings: ['to eat'],
          type: LearningItemType.vocabulary,
          jlptLevel: 'N5',
        ),
      );
      expect(presentation.primaryMeaning, 'to eat');
    });
  });

  group('CurriculumRepository', () {
    test('parseJsonString loads mixed types', () {
      const raw = '''
      [
        {"id":"k1","expression":"日","meanings":["day"],"type":"kanji","jlptLevel":"N5"},
        {"id":"v1","expression":"食べる","reading":"たべる","meanings":["to eat"],"type":"vocabulary","jlptLevel":"N5"},
        {"id":"h1","expression":"ねこ","meanings":["cat"],"type":"hiragana","jlptLevel":"N5","focusCharacter":"ね"},
        {"id":"t1","expression":"パン","meanings":["bread"],"type":"katakana","jlptLevel":"N5"}
      ]
      ''';
      final items = CurriculumRepository.parseJsonString(raw);
      expect(items, hasLength(4));
      expect(items.map((e) => e.type).toSet(), {
        LearningItemType.kanji,
        LearningItemType.vocabulary,
        LearningItemType.hiragana,
        LearningItemType.katakana,
      });
    });
  });

  group('LearningCardService', () {
    late PreferencesService prefs;
    late _FakeDictionary dictionary;
    late DictionaryLearningPool pool;
    late LearningCardService service;

    final poolItems = [
      const JapaneseLearningItem(
        id: 'jmdict_a',
        expression: '食べる',
        reading: 'たべる',
        meanings: ['to eat'],
        type: LearningItemType.vocabulary,
        jlptLevel: 'N5',
        enrichedFromDictionary: true,
      ),
      const JapaneseLearningItem(
        id: 'jmdict_b',
        expression: '飲む',
        reading: 'のむ',
        meanings: ['to drink'],
        type: LearningItemType.vocabulary,
        jlptLevel: 'N5',
        enrichedFromDictionary: true,
      ),
      const JapaneseLearningItem(
        id: 'jmdict_c',
        expression: '複雑',
        reading: 'ふくざつ',
        meanings: ['complicated'],
        type: LearningItemType.vocabulary,
        jlptLevel: 'N4',
        enrichedFromDictionary: true,
      ),
    ];

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = PreferencesService(await SharedPreferences.getInstance());
      dictionary = _FakeDictionary();
      dictionary.ready = true;
      pool = DictionaryLearningPool(dictionary: dictionary);
      pool.seedCache(
        poolItems,
        jlptLevel: 'N5',
        types: prefs.enabledTypes,
      );
      service = LearningCardService(
        curriculumRepository: CurriculumRepository(),
        dictionary: dictionary,
        preferences: prefs,
        pool: pool,
      );
      await service.load();
    });

    test('enriches from dictionary when ready and adds romaji', () async {
      dictionary.entries['食べる'] = const JapaneseDictionaryEntry(
        id: '1',
        expression: '食べる',
        readings: ['たべる'],
        meanings: ['to eat', 'to consume'],
      );

      final item = await service.resolve(
        const JapaneseLearningItem(
          id: 'a',
          expression: '食べる',
          reading: 'たべる',
          meanings: ['to eat'],
          type: LearningItemType.vocabulary,
          jlptLevel: 'N5',
        ),
      );

      expect(item.enrichedFromDictionary, isTrue);
      expect(item.meanings.first, 'to eat');
      expect(item.romanization, 'taberu');
    });

    test('falls back to curriculum when lookup fails', () async {
      final item = await service.resolve(
        const JapaneseLearningItem(
          id: 'missing',
          expression: '未知語',
          reading: 'みちご',
          meanings: ['unknown word'],
          type: LearningItemType.vocabulary,
          jlptLevel: 'N5',
        ),
      );
      expect(item.enrichedFromDictionary, isFalse);
      expect(item.primaryMeaning, 'unknown word');
      expect(item.romanization, 'michigo');
    });

    test('selects cards without immediate repeats when possible', () async {
      final first = await service.nextCard();
      final second = await service.nextCard();
      expect(first.id, isNot(second.id));
    });

    test('N4 level includes N5 items cumulatively', () async {
      await prefs.setJlptLevel('N4');
      pool.seedCache(
        poolItems,
        jlptLevel: 'N4',
        types: prefs.enabledTypes,
      );
      final stats = service.poolStats;
      expect(stats.totalEligible, greaterThan(2));
      expect(stats.byLevel['N5'], isNotNull);
    });

    test('empty pool when level has no matching types', () async {
      await prefs.setJlptLevel('N3');
      await prefs.setEnabledTypes({LearningItemType.katakana});
      pool.seedCache(
        poolItems,
        jlptLevel: 'N3',
        types: {LearningItemType.katakana},
      );
      final card = await service.nextCard();
      expect(card.id, 'pool_empty');
      expect(service.poolEmpty, isTrue);
    });
  });

  group('JlptLevel', () {
    test('cumulative levels', () {
      expect(JlptLevel.cumulativeFor('N5'), ['N5']);
      expect(JlptLevel.cumulativeFor('N4'), ['N5', 'N4']);
      expect(JlptLevel.cumulativeFor('N3'), ['N5', 'N4', 'N3']);
    });
  });
}

class _FakeDictionary implements JapaneseDictionary {
  bool ready = false;
  final Map<String, JapaneseDictionaryEntry> entries = {};

  @override
  bool get isReady => ready;

  @override
  String get statusLabel => ready ? 'Ready' : 'Not ready';

  @override
  Future<void> initialize() async {
    ready = true;
  }

  @override
  Future<int> entryCount() async => ready ? 1000 : 0;

  @override
  Future<Entry?> getByIndex(int index) async => null;

  @override
  Future<List<Entry>> iterEntries({
    required int start,
    required int count,
  }) async =>
      const [];

  @override
  Future<List<JapaneseDictionaryEntry>> lookupExact(String term) async {
    final entry = entries[term];
    return entry == null ? const [] : [entry];
  }

  @override
  Future<List<JapaneseDictionaryEntry>> search(String query) async =>
      lookupExact(query);
}
