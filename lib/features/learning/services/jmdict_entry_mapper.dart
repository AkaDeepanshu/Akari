import 'package:jmdict_fast/jmdict_fast.dart';

import 'package:akari/core/models/japanese_learning_item.dart';
import 'package:akari/core/models/jlpt_level.dart';

/// Maps raw JMdict [Entry] values to app learning items with JLPT heuristics.
abstract final class JmdictEntryMapper {
  static const _n5Tags = {'ichi1', 'news1', 'spec1'};
  static const _n4Tags = {'ichi2', 'news2', 'spec2', 'gai1'};
  static const _n3Tags = {'gai2', 'news2k', 'news2k3'};

  static const _skipPosPrefixes = {
    'prefix',
    'suffix',
    'counter',
    'symbol',
    'abbreviation',
    'unclassified',
    'archaic',
  };

  static JapaneseLearningItem? toLearningItem(Entry entry) {
    final expression = _expression(entry);
    if (expression.isEmpty) return null;

    final reading = _reading(entry);
    final meanings = _englishMeanings(entry);
    if (meanings.isEmpty) return null;

    if (!_isLearnerFriendly(entry, expression)) return null;

    final jlpt = _inferJlpt(entry);
    final type = _inferType(expression);

    return JapaneseLearningItem(
      id: 'jmdict_${entry.id}',
      expression: expression,
      reading: reading,
      meanings: meanings.take(4).toList(),
      type: type,
      jlptLevel: jlpt,
      enrichedFromDictionary: true,
    );
  }

  static String _expression(Entry entry) {
    if (entry.kanji.isNotEmpty) return entry.kanji.first.text;
    if (entry.kana.isNotEmpty) return entry.kana.first.text;
    return '';
  }

  static String? _reading(Entry entry) {
    if (entry.kana.isEmpty) return null;
    return entry.kana.first.text;
  }

  static List<String> _englishMeanings(Entry entry) {
    final out = <String>[];
    for (final sense in entry.sense) {
      for (final gloss in sense.gloss) {
        if (gloss.lang == 'eng' || gloss.lang.isEmpty) {
          final t = gloss.text.trim();
          if (t.isNotEmpty && !out.contains(t)) out.add(t);
        }
      }
    }
    return out;
  }

  static bool _isLearnerFriendly(Entry entry, String expression) {
    if (expression.length > 12) return false;
    if (expression.contains('・') && expression.length > 8) return false;

    for (final sense in entry.sense) {
      for (final pos in sense.partOfSpeech) {
        final lower = pos.toLowerCase();
        if (_skipPosPrefixes.any(lower.startsWith)) return false;
      }
    }

    final tags = _allTags(entry);
    // Skip extremely rare entries with no frequency signal at all.
    if (tags.isEmpty &&
        !entry.kanji.any((k) => k.common) &&
        !entry.kana.any((k) => k.common)) {
      return false;
    }
    return true;
  }

  static Set<String> _allTags(Entry entry) {
    final tags = <String>{};
    for (final k in entry.kanji) {
      tags.addAll(k.tags);
    }
    for (final k in entry.kana) {
      tags.addAll(k.tags);
    }
    for (final s in entry.sense) {
      tags.addAll(s.misc);
    }
    return tags;
  }

  /// Infer JLPT tier from JMdict frequency tags (ichi/news/spec/gai).
  static String _inferJlpt(Entry entry) {
    final tags = _allTags(entry);
    if (tags.any(_n5Tags.contains) ||
        entry.kanji.any((k) => k.common) ||
        entry.kana.any((k) => k.common)) {
      return JlptLevel.n5;
    }
    if (tags.any(_n4Tags.contains)) return JlptLevel.n4;
    if (tags.any(_n3Tags.contains)) return JlptLevel.n3;
    return JlptLevel.n3;
  }

  static LearningItemType _inferType(String expression) {
    if (expression.runes.length == 1 &&
        _isKanji(String.fromCharCode(expression.runes.first))) {
      return LearningItemType.kanji;
    }
    if (_isMostlyKatakana(expression)) return LearningItemType.katakana;
    if (_isMostlyHiragana(expression)) return LearningItemType.hiragana;
    return LearningItemType.vocabulary;
  }

  static bool _isKanji(String ch) {
    final c = ch.runes.first;
    return (c >= 0x4E00 && c <= 0x9FFF) ||
        (c >= 0x3400 && c <= 0x4DBF) ||
        (c >= 0x20000 && c <= 0x2A6DF);
  }

  static bool _isMostlyKatakana(String s) {
    if (s.isEmpty) return false;
    var kata = 0;
    for (final r in s.runes) {
      if (r >= 0x30A0 && r <= 0x30FF) kata++;
    }
    return kata >= s.runes.length * 0.7;
  }

  static bool _isMostlyHiragana(String s) {
    if (s.isEmpty) return false;
    var hira = 0;
    for (final r in s.runes) {
      if (r >= 0x3040 && r <= 0x309F) hira++;
    }
    return hira >= s.runes.length * 0.7;
  }

  static bool matchesLevel(String selectedLevel, JapaneseLearningItem item) {
    return JlptLevel.includes(selectedLevel, item.jlptLevel);
  }
}
