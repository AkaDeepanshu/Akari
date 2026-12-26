import 'dart:convert';

import 'package:akari/core/models/example_sentence.dart';
import 'package:akari/core/utils/app_logger.dart';
import 'package:akari/features/dictionary/data/jotoba_models.dart';
import 'package:http/http.dart' as http;

/// HTTP client for the public Jotoba search API (https://jotoba.de/docs.html).
class JotobaApiClient {
  JotobaApiClient({
    http.Client? client,
    this.baseUrl = 'https://jotoba.de',
    this.timeout = const Duration(seconds: 8),
  }) : _client = client ?? http.Client();

  final http.Client _client;
  final String baseUrl;
  final Duration timeout;

  Future<JotobaSearchResponse> searchWords(String query) async {
    final body = await _post('/api/search/words', query);
    return parseWordSearch(body);
  }

  Future<JotobaSearchResponse> searchKanji(String query) async {
    final body = await _post('/api/search/kanji', query);
    return parseKanjiSearch(body);
  }

  Future<List<ExampleSentence>> searchSentences(String query) async {
    final body = await _post('/api/search/sentences', query);
    return parseSentences(body);
  }

  /// Visible for unit tests.
  JotobaSearchResponse searchWordsFromJson(Map<String, dynamic> json) =>
      parseWordSearch(json);

  /// Visible for unit tests.
  JotobaSearchResponse searchKanjiFromJson(Map<String, dynamic> json) =>
      parseKanjiSearch(json);

  Future<Map<String, dynamic>> _post(String path, String query) async {
    final uri = Uri.parse('$baseUrl$path');
    final response = await _client
        .post(
          uri,
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode({
            'query': query,
            'language': 'English',
            'no_english': false,
          }),
        )
        .timeout(timeout);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw JotobaApiException(
        'HTTP ${response.statusCode}',
        statusCode: response.statusCode,
      );
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const JotobaApiException('Unexpected response shape');
    }
    return decoded;
  }

  JotobaSearchResponse parseWordSearch(Map<String, dynamic> json) {
    final wordsRaw = json['words'];
    if (wordsRaw is! List) {
      return const JotobaSearchResponse();
    }

    final words = <JotobaWordResult>[];
    for (final raw in wordsRaw) {
      if (raw is! Map<String, dynamic>) continue;
      try {
        words.add(_parseWord(raw));
      } catch (e, st) {
        AppLogger.e('Jotoba', e, st);
      }
    }
    return JotobaSearchResponse(words: words);
  }

  JotobaWordResult _parseWord(Map<String, dynamic> json) {
    final readingObj = json['reading'];
    String? kanji;
    String? reading;
    if (readingObj is Map<String, dynamic>) {
      kanji = readingObj['kanji'] as String?;
      reading = readingObj['kana'] as String?;
    }

    final sensesRaw = json['senses'];
    final meanings = <String>[];
    final pos = <String>{};
    if (sensesRaw is List) {
      for (final sense in sensesRaw) {
        if (sense is! Map<String, dynamic>) continue;
        final glosses = sense['glosses'];
        if (glosses is List) {
          for (final g in glosses) {
            final text = g.toString().trim();
            if (text.isNotEmpty && !meanings.contains(text)) {
              meanings.add(text);
            }
          }
        }
        final posRaw = sense['pos'];
        if (posRaw is List) {
          for (final p in posRaw) {
            if (p is Map) {
              pos.addAll(p.keys.map((e) => e.toString()));
            }
          }
        }
      }
    }

    return JotobaWordResult(
      kanji: kanji,
      reading: reading,
      meanings: meanings,
      partsOfSpeech: pos.toList(),
    );
  }

  JotobaSearchResponse parseKanjiSearch(Map<String, dynamic> json) {
    final kanjiRaw = json['kanji'];
    if (kanjiRaw is! List) {
      return const JotobaSearchResponse();
    }

    final kanji = <JotobaKanjiResult>[];
    for (final raw in kanjiRaw) {
      if (raw is! Map<String, dynamic>) continue;
      try {
        kanji.add(_parseKanji(raw));
      } catch (e, st) {
        AppLogger.e('Jotoba', e, st);
      }
    }
    return JotobaSearchResponse(kanji: kanji);
  }

  JotobaKanjiResult _parseKanji(Map<String, dynamic> json) {
    final literal = json['literal']?.toString() ?? '';
    final meaningsRaw = json['meanings'];
    final meanings = meaningsRaw is List
        ? meaningsRaw.map((e) => e.toString()).toList()
        : <String>[];

    List<String> parseReadingList(dynamic raw) {
      if (raw is! List) return const [];
      return raw.map((e) => e.toString()).toList();
    }

    final jlpt = json['jlpt'];
    String? jlptLevel;
    if (jlpt is int) {
      jlptLevel = 'N$jlpt';
    }

    return JotobaKanjiResult(
      kanji: literal,
      meanings: meanings,
      onyomi: parseReadingList(json['onyomi']),
      kunyomi: parseReadingList(json['kunyomi']),
      strokeCount: json['stroke_count'] as int?,
      grade: json['grade'] as int?,
      jlptLevel: jlptLevel,
    );
  }

  List<ExampleSentence> parseSentences(Map<String, dynamic> json) {
    final raw = json['sentences'];
    if (raw is! List) return const [];

    final sentences = <ExampleSentence>[];
    for (final item in raw) {
      if (item is! Map<String, dynamic>) continue;
      final japanese = item['content']?.toString() ?? '';
      final english =
          item['translation']?.toString() ?? item['eng']?.toString() ?? '';
      if (japanese.isEmpty) continue;
      sentences.add(
        ExampleSentence(
          japanese: japanese,
          english: english,
          furigana: item['furigana']?.toString(),
        ),
      );
    }
    return sentences;
  }

  void dispose() => _client.close();
}

class JotobaApiException implements Exception {
  const JotobaApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => 'JotobaApiException: $message';
}
