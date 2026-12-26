import 'package:akari/core/constants/platform_channels.dart';
import 'package:akari/core/models/speech_settings.dart';
import 'package:akari/core/utils/app_logger.dart';
import 'package:akari/platform/text_to_speech_service.dart';
import 'package:flutter/services.dart';

class AndroidTextToSpeechService implements TextToSpeechService {
  AndroidTextToSpeechService({MethodChannel? channel})
      : _channel = channel ?? const MethodChannel(PlatformChannels.tts);

  final MethodChannel _channel;
  TtsAvailability _availability = TtsAvailability.unknown;

  @override
  Future<void> initialize() async {
    try {
      final status = await _channel.invokeMethod<String>('initialize');
      _availability = _mapStatus(status);
      AppLogger.d('TTS', 'initialize status=$status -> $_availability');
    } on MissingPluginException {
      _availability = TtsAvailability.unsupported;
      AppLogger.d('TTS', 'Plugin unavailable');
    } catch (e, st) {
      AppLogger.e('TTS', e, st);
      _availability = TtsAvailability.unknown;
    }
  }

  @override
  Future<TtsAvailability> availability() async {
    try {
      final result = await _channel.invokeMethod<String>('availability');
      _availability = _mapStatus(result);
      return _availability;
    } on MissingPluginException {
      return TtsAvailability.unsupported;
    } catch (e, st) {
      AppLogger.e('TTS', e, st);
      return _availability;
    }
  }

  TtsAvailability _mapStatus(String? status) {
    return switch (status) {
      'ready' => TtsAvailability.ready,
      'unsupported' => TtsAvailability.unsupported,
      'missing_language' => TtsAvailability.missingLanguageData,
      'needs_google_tts' => TtsAvailability.needsGoogleTts,
      _ => TtsAvailability.unknown,
    };
  }

  @override
  Future<bool> isJapaneseAvailable() async {
    final state = await availability();
    return state == TtsAvailability.ready;
  }

  @override
  Future<bool> speakJapanese(String text) async {
    if (text.trim().isEmpty) return false;
    if (_availability != TtsAvailability.ready) {
      await initialize();
    }
    if (_availability != TtsAvailability.ready) {
      AppLogger.d('TTS', 'speak blocked — availability=$_availability');
      return false;
    }
    try {
      final result = await _channel.invokeMethod<Map<Object?, Object?>>(
        'speak',
        {'text': text},
      );
      if (result != null) {
        _availability = _mapStatus(result['availability'] as String?);
        final success = result['success'] == true;
        if (!success) {
          AppLogger.d(
            'TTS',
            'speak failed code=${result['errorCode']} availability=$_availability',
          );
        }
        return success;
      }
      return false;
    } on MissingPluginException {
      return false;
    } catch (e, st) {
      AppLogger.e('TTS', e, st);
      return false;
    }
  }

  @override
  Future<void> stop() async {
    try {
      await _channel.invokeMethod<void>('stop');
    } on MissingPluginException {
      // no-op
    } catch (e, st) {
      AppLogger.e('TTS', e, st);
    }
  }

  @override
  Future<void> setSpeechRate(SpeechSpeed speed) async {
    try {
      await _channel.invokeMethod<void>('setSpeechRate', {
        'rate': speed.ttsRate,
      });
    } on MissingPluginException {
      // no-op
    } catch (e, st) {
      AppLogger.e('TTS', e, st);
    }
  }

  Future<void> openTtsSettings() async {
    try {
      await _channel.invokeMethod<void>('openTtsSettings');
    } on MissingPluginException {
      // no-op
    } catch (e, st) {
      AppLogger.e('TTS', e, st);
    }
  }

  @override
  Future<void> dispose() async {
    try {
      await _channel.invokeMethod<void>('dispose');
    } on MissingPluginException {
      // no-op
    } catch (e, st) {
      AppLogger.e('TTS', e, st);
    } finally {
      _availability = TtsAvailability.unknown;
    }
  }
}
