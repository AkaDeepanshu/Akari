/// JLPT level helpers — cumulative study sets (N3 includes N4+N5, etc.).
abstract final class JlptLevel {
  static const n5 = 'N5';
  static const n4 = 'N4';
  static const n3 = 'N3';
  static const all = 'All';

  static const ordered = [n5, n4, n3];

  /// Levels included when studying [selectedLevel] cumulatively.
  static List<String> cumulativeFor(String selectedLevel) {
    return switch (selectedLevel) {
      n3 => [n5, n4, n3],
      n4 => [n5, n4],
      n5 => [n5],
      all => [n5, n4, n3],
      _ => [n5],
    };
  }

  static bool includes(String selectedLevel, String itemLevel) {
    return cumulativeFor(selectedLevel).contains(itemLevel);
  }
}
