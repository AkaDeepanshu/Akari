import 'package:akari/core/models/speech_settings.dart';
import 'package:akari/platform/text_to_speech_service.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeTextToSpeechService implements TextToSpeechService {
  bool initialized = false;
  bool disposed = false;
  String? lastSpoken;
  SpeechSpeed? lastSpeed;
  TtsAvailability availabilityResult = TtsAvailability.ready;

  @override
  Future<void> initialize() async {
    initialized = true;
  }

  @override
  Future<TtsAvailability> availability() async => availabilityResult;

  @override
  Future<bool> isJapaneseAvailable() async =>
      availabilityResult == TtsAvailability.ready;

  @override
  Future<bool> speakJapanese(String text) async {
    lastSpoken = text;
    return availabilityResult == TtsAvailability.ready;
  }

  @override
  Future<void> stop() async {}

  @override
  Future<void> setSpeechRate(SpeechSpeed speed) async {
    lastSpeed = speed;
  }

  @override
  Future<void> dispose() async {
    disposed = true;
  }
}

void main() {
  test('TTS service speak and dispose', () async {
    final tts = FakeTextToSpeechService();
    await tts.initialize();
    expect(tts.initialized, isTrue);

    expect(await tts.speakJapanese('食べる'), isTrue);
    expect(tts.lastSpoken, '食べる');

    await tts.setSpeechRate(SpeechSpeed.slow);
    expect(tts.lastSpeed, SpeechSpeed.slow);

    await tts.dispose();
    expect(tts.disposed, isTrue);
  });

  test('TTS unavailable state', () async {
    final tts = FakeTextToSpeechService()
      ..availabilityResult = TtsAvailability.missingLanguageData;
    expect(await tts.isJapaneseAvailable(), isFalse);
    expect(await tts.availability(), TtsAvailability.missingLanguageData);
  });
}
