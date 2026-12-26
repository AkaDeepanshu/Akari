import 'package:akari/core/models/speech_settings.dart';

/// Platform-agnostic Japanese TTS — Android implementation via MethodChannel.
abstract class TextToSpeechService {
  Future<void> initialize();

  Future<TtsAvailability> availability();

  Future<bool> isJapaneseAvailable();

  Future<bool> speakJapanese(String text);

  Future<void> stop();

  Future<void> setSpeechRate(SpeechSpeed speed);

  Future<void> dispose();
}
