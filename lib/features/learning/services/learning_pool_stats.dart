import 'package:akari/core/models/japanese_learning_item.dart';

/// Counts for the active learning pool (eligible items after filters).
class LearningPoolStats {
  const LearningPoolStats({
    required this.totalEligible,
    required this.byType,
    required this.byLevel,
    required this.isEmpty,
    this.sourceLabel,
  });

  final int totalEligible;
  final Map<LearningItemType, int> byType;
  final Map<String, int> byLevel;
  final bool isEmpty;
  final String? sourceLabel;

  String get summaryLabel {
    if (sourceLabel != null && sourceLabel!.isNotEmpty) {
      if (isEmpty) return '$sourceLabel · adjust filters';
      return '$sourceLabel · $totalEligible ready';
    }
    if (isEmpty) return 'No words match your filters';
    final parts = <String>['$totalEligible words'];
    final levelParts = byLevel.entries
        .where((e) => e.value > 0)
        .map((e) => '${e.key}: ${e.value}')
        .join(' · ');
    if (levelParts.isNotEmpty) parts.add(levelParts);
    return parts.join(' · ');
  }
}
