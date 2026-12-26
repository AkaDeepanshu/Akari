import 'package:akari/core/models/japanese_dictionary_entry.dart';
import 'package:akari/core/utils/app_logger.dart';
import 'package:akari/features/learning/services/japanese_dictionary.dart';
import 'package:flutter/foundation.dart';
import 'package:jmdict_fast/jmdict_fast.dart';

class JmdictFastDictionary implements JapaneseDictionary {
  Dict? _dict;
  String _status = 'Not initialized';
  bool _ready = false;
  int _count = 0;

  @override
  bool get isReady => _ready;

  @override
  String get statusLabel => _status;

  @override
  Future<void> initialize() async {
    _status = 'Preparing offline dictionary…';
    AppLogger.d('Dictionary', 'Initializing jmdict_fast');

    if (kIsWeb) {
      _ready = false;
      _status = 'Unavailable on web';
      throw UnsupportedError(
        'jmdict_fast requires a native target (Android). '
        'Run with: flutter run -d <android-device>',
      );
    }

    try {
      final dict = await JmdictFast.install();
      final count = await dict.entryCountInt();
      _dict = dict;
      _count = count;
      _ready = true;
      _status = 'Ready · $count entries';
      AppLogger.d('Dictionary', 'Initialized with $count entries');
    } catch (e, st) {
      _ready = false;
      _status = 'Unavailable';
      AppLogger.e('Dictionary', e, st);
      rethrow;
    }
  }

  @override
  Future<int> entryCount() async => _count;

  @override
  Future<Entry?> getByIndex(int index) async {
    final dict = _dict;
    if (dict == null || index < 0 || index >= _count) return null;
    return dict.get_(seqId: BigInt.from(index));
  }

  @override
  Future<List<Entry>> iterEntries({
    required int start,
    required int count,
  }) async {
    final dict = _dict;
    if (dict == null || start >= _count) return const [];
    final safeCount = count.clamp(0, _count - start);
    return dict.iterEntries(
      start: BigInt.from(start),
      count: BigInt.from(safeCount),
    );
  }

  @override
  Future<List<JapaneseDictionaryEntry>> lookupExact(String term) async {
    final dict = _dict;
    if (dict == null) return const [];
    try {
      final hits = await dict.lookupExact(term: term);
      AppLogger.d('Dictionary', 'lookupExact("$term") → ${hits.length}');
      return hits.map(_mapResult).toList();
    } catch (e, st) {
      AppLogger.e('Dictionary', e, st);
      return const [];
    }
  }

  @override
  Future<List<JapaneseDictionaryEntry>> search(String query) async {
    final dict = _dict;
    if (dict == null) return const [];
    try {
      final hits = await dict.lookupPartial(prefix: query);
      return hits.map(_mapResult).toList();
    } catch (e, st) {
      AppLogger.e('Dictionary', e, st);
      return const [];
    }
  }

  JapaneseDictionaryEntry _mapResult(LookupResult result) {
    final entry = result.entry;
    final kanji = entry.kanji.map((k) => k.text).toList();
    final kana = entry.kana.map((k) => k.text).toList();
    final expression = kanji.isNotEmpty
        ? kanji.first
        : (kana.isNotEmpty ? kana.first : result.matchKey);

    final meanings = <String>[];
    final pos = <String>{};
    for (final sense in entry.sense) {
      pos.addAll(sense.partOfSpeech);
      for (final gloss in sense.gloss) {
        if (gloss.lang == 'eng' || gloss.lang.isEmpty) {
          meanings.add(gloss.text);
        }
      }
    }

    return JapaneseDictionaryEntry(
      id: entry.id,
      expression: expression,
      readings: kana,
      meanings: meanings,
      partOfSpeech: pos.toList(),
    );
  }
}
