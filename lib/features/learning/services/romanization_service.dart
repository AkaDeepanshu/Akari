/// Hepburn-style kana → romaji for V1 offline cards.
///
/// Does not call remote APIs. Handles common beginner cases including
/// digraphs, っ/ッ sokuon, ン/ん, and long-vowel mark ー.
class RomanizationService {
  const RomanizationService();

  /// Convert a reading string that may include kana, ASCII, `/`, and `.`
  /// (okurigana markers like た.べる).
  String? fromReading(String? reading) {
    if (reading == null) return null;
    final trimmed = reading.trim();
    if (trimmed.isEmpty) return null;

    // Already Latin-only (aside from separators) — normalize casing.
    if (_isMostlyLatin(trimmed)) {
      return trimmed.toLowerCase();
    }

    final buffer = StringBuffer();
    final chars = trimmed.replaceAll('.', '').split('');
    var i = 0;
    while (i < chars.length) {
      final ch = chars[i];
      if (ch == '/' || ch == ' ' || ch == '·' || ch == '・') {
        buffer.write(ch == '・' ? ' / ' : ch);
        i++;
        continue;
      }

      // Sokuon: double next consonant.
      if (ch == 'っ' || ch == 'ッ') {
        final nextRomaji = _peekRomaji(chars, i + 1);
        if (nextRomaji != null && nextRomaji.isNotEmpty) {
          final c = nextRomaji[0];
          if (_isConsonant(c)) buffer.write(c);
        }
        i++;
        continue;
      }

      // Try digraph first (きゃ, シュ, …).
      if (i + 1 < chars.length) {
        final pair = ch + chars[i + 1];
        final digraph = _kanaToRomaji[pair];
        if (digraph != null) {
          buffer.write(digraph);
          i += 2;
          continue;
        }
      }

      final single = _kanaToRomaji[ch];
      if (single != null) {
        buffer.write(single);
        i++;
        continue;
      }

      // Long vowel mark: extend previous vowel.
      if (ch == 'ー') {
        final soFar = buffer.toString();
        if (soFar.isNotEmpty) {
          final last = soFar[soFar.length - 1];
          if ('aeiou'.contains(last)) buffer.write(last);
        }
        i++;
        continue;
      }

      // Pass through unknown characters (kanji leftovers, punctuation).
      if (RegExp(r'[A-Za-z0-9]').hasMatch(ch)) {
        buffer.write(ch.toLowerCase());
      }
      i++;
    }

    final result = buffer.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
    return result.isEmpty ? null : result;
  }

  /// Prefer existing latin reading; otherwise romanize kana reading/expression.
  String? resolve({required String expression, String? reading}) {
    if (reading != null && _isMostlyLatin(reading)) {
      return reading.trim().toLowerCase();
    }
    final fromReadingResult = fromReading(reading);
    if (fromReadingResult != null) return fromReadingResult;
    return fromReading(expression);
  }

  String? _peekRomaji(List<String> chars, int index) {
    if (index >= chars.length) return null;
    if (index + 1 < chars.length) {
      final digraph = _kanaToRomaji[chars[index] + chars[index + 1]];
      if (digraph != null) return digraph;
    }
    return _kanaToRomaji[chars[index]];
  }

  bool _isMostlyLatin(String value) {
    final letters = value.replaceAll(RegExp(r'[\s/·・.\-]'), '');
    if (letters.isEmpty) return false;
    return RegExp(r'^[A-Za-z]+$').hasMatch(letters);
  }

  bool _isConsonant(String c) => RegExp(r'[bcdfghjklmnpqrstvwxyz]').hasMatch(c);

  static const Map<String, String> _kanaToRomaji = {
    // Hiragana
    'あ': 'a', 'い': 'i', 'う': 'u', 'え': 'e', 'お': 'o',
    'か': 'ka', 'き': 'ki', 'く': 'ku', 'け': 'ke', 'こ': 'ko',
    'さ': 'sa', 'し': 'shi', 'す': 'su', 'せ': 'se', 'そ': 'so',
    'た': 'ta', 'ち': 'chi', 'つ': 'tsu', 'て': 'te', 'と': 'to',
    'な': 'na', 'に': 'ni', 'ぬ': 'nu', 'ね': 'ne', 'の': 'no',
    'は': 'ha', 'ひ': 'hi', 'ふ': 'fu', 'へ': 'he', 'ほ': 'ho',
    'ま': 'ma', 'み': 'mi', 'む': 'mu', 'め': 'me', 'も': 'mo',
    'や': 'ya', 'ゆ': 'yu', 'よ': 'yo',
    'ら': 'ra', 'り': 'ri', 'る': 'ru', 'れ': 're', 'ろ': 'ro',
    'わ': 'wa', 'を': 'o', 'ん': 'n',
    'が': 'ga', 'ぎ': 'gi', 'ぐ': 'gu', 'げ': 'ge', 'ご': 'go',
    'ざ': 'za', 'じ': 'ji', 'ず': 'zu', 'ぜ': 'ze', 'ぞ': 'zo',
    'だ': 'da', 'ぢ': 'ji', 'づ': 'zu', 'で': 'de', 'ど': 'do',
    'ば': 'ba', 'び': 'bi', 'ぶ': 'bu', 'べ': 'be', 'ぼ': 'bo',
    'ぱ': 'pa', 'ぴ': 'pi', 'ぷ': 'pu', 'ぺ': 'pe', 'ぽ': 'po',
    'きゃ': 'kya', 'きゅ': 'kyu', 'きょ': 'kyo',
    'しゃ': 'sha', 'しゅ': 'shu', 'しょ': 'sho',
    'ちゃ': 'cha', 'ちゅ': 'chu', 'ちょ': 'cho',
    'にゃ': 'nya', 'にゅ': 'nyu', 'にょ': 'nyo',
    'ひゃ': 'hya', 'ひゅ': 'hyu', 'ひょ': 'hyo',
    'みゃ': 'mya', 'みゅ': 'myu', 'みょ': 'myo',
    'りゃ': 'rya', 'りゅ': 'ryu', 'りょ': 'ryo',
    'ぎゃ': 'gya', 'ぎゅ': 'gyu', 'ぎょ': 'gyo',
    'じゃ': 'ja', 'じゅ': 'ju', 'じょ': 'jo',
    'びゃ': 'bya', 'びゅ': 'byu', 'びょ': 'byo',
    'ぴゃ': 'pya', 'ぴゅ': 'pyu', 'ぴょ': 'pyo',
    'ぁ': 'a', 'ぃ': 'i', 'ぅ': 'u', 'ぇ': 'e', 'ぉ': 'o',
    'ゃ': 'ya', 'ゅ': 'yu', 'ょ': 'yo', 'ゎ': 'wa',
    // Katakana
    'ア': 'a', 'イ': 'i', 'ウ': 'u', 'エ': 'e', 'オ': 'o',
    'カ': 'ka', 'キ': 'ki', 'ク': 'ku', 'ケ': 'ke', 'コ': 'ko',
    'サ': 'sa', 'シ': 'shi', 'ス': 'su', 'セ': 'se', 'ソ': 'so',
    'タ': 'ta', 'チ': 'chi', 'ツ': 'tsu', 'テ': 'te', 'ト': 'to',
    'ナ': 'na', 'ニ': 'ni', 'ヌ': 'nu', 'ネ': 'ne', 'ノ': 'no',
    'ハ': 'ha', 'ヒ': 'hi', 'フ': 'fu', 'ヘ': 'he', 'ホ': 'ho',
    'マ': 'ma', 'ミ': 'mi', 'ム': 'mu', 'メ': 'me', 'モ': 'mo',
    'ヤ': 'ya', 'ユ': 'yu', 'ヨ': 'yo',
    'ラ': 'ra', 'リ': 'ri', 'ル': 'ru', 'レ': 're', 'ロ': 'ro',
    'ワ': 'wa', 'ヲ': 'o', 'ン': 'n',
    'ガ': 'ga', 'ギ': 'gi', 'グ': 'gu', 'ゲ': 'ge', 'ゴ': 'go',
    'ザ': 'za', 'ジ': 'ji', 'ズ': 'zu', 'ゼ': 'ze', 'ゾ': 'zo',
    'ダ': 'da', 'ヂ': 'ji', 'ヅ': 'zu', 'デ': 'de', 'ド': 'do',
    'バ': 'ba', 'ビ': 'bi', 'ブ': 'bu', 'ベ': 'be', 'ボ': 'bo',
    'パ': 'pa', 'ピ': 'pi', 'プ': 'pu', 'ペ': 'pe', 'ポ': 'po',
    'キャ': 'kya', 'キュ': 'kyu', 'キョ': 'kyo',
    'シャ': 'sha', 'シュ': 'shu', 'ショ': 'sho',
    'チャ': 'cha', 'チュ': 'chu', 'チョ': 'cho',
    'ニャ': 'nya', 'ニュ': 'nyu', 'ニョ': 'nyo',
    'ヒャ': 'hya', 'ヒュ': 'hyu', 'ヒョ': 'hyo',
    'ミャ': 'mya', 'ミュ': 'myu', 'ミョ': 'myo',
    'リャ': 'rya', 'リュ': 'ryu', 'リョ': 'ryo',
    'ギャ': 'gya', 'ギュ': 'gyu', 'ギョ': 'gyo',
    'ジャ': 'ja', 'ジュ': 'ju', 'ジョ': 'jo',
    'ビャ': 'bya', 'ビュ': 'byu', 'ビョ': 'byo',
    'ピャ': 'pya', 'ピュ': 'pyu', 'ピョ': 'pyo',
    'ァ': 'a', 'ィ': 'i', 'ゥ': 'u', 'ェ': 'e', 'ォ': 'o',
    'ャ': 'ya', 'ュ': 'yu', 'ョ': 'yo', 'ヮ': 'wa',
    'ヴ': 'vu',
  };
}
