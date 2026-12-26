import 'package:akari/core/models/japanese_dictionary_entry.dart';
import 'package:jmdict_fast/jmdict_fast.dart';

/// Dictionary abstraction — UI must not depend on jmdict_fast types.
abstract class JapaneseDictionary {
  Future<void> initialize();

  bool get isReady;

  String get statusLabel;

  /// Total entries in the installed JMdict index.
  Future<int> entryCount();

  /// Random access by sequential index (0 .. entryCount-1).
  Future<Entry?> getByIndex(int index);

  /// Scan a slice of the dictionary — used to warm the learning pool.
  Future<List<Entry>> iterEntries({required int start, required int count});

  Future<List<JapaneseDictionaryEntry>> lookupExact(String term);

  Future<List<JapaneseDictionaryEntry>> search(String query);
}
