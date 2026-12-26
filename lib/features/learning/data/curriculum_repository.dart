import 'dart:convert';

import 'package:akari/core/models/japanese_learning_item.dart';
import 'package:akari/core/utils/app_logger.dart';
import 'package:flutter/services.dart';

/// Loads optional kana seed cards — the main word pool comes from JMdict.
class CurriculumRepository {
  CurriculumRepository({
    this.kanaSeedsPath = 'assets/curriculum/kana_seeds.json',
  });

  final String kanaSeedsPath;
  List<JapaneseLearningItem>? _kanaCache;

  Future<List<JapaneseLearningItem>> loadKanaSeeds() async {
    if (_kanaCache != null) return _kanaCache!;
    try {
      final raw = await rootBundle.loadString(kanaSeedsPath);
      _kanaCache = parseJsonString(raw);
      AppLogger.d('Curriculum', 'Loaded ${_kanaCache!.length} kana seeds');
    } catch (e, st) {
      AppLogger.e('Curriculum', e, st);
      _kanaCache = const [];
    }
    return _kanaCache!;
  }

  static List<JapaneseLearningItem> parseJsonString(String raw) {
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((e) => JapaneseLearningItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
