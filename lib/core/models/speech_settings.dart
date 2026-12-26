enum SpeechSpeed { slow, normal, fast }

extension SpeechSpeedX on SpeechSpeed {
  double get ttsRate {
    switch (this) {
      case SpeechSpeed.slow:
        return 0.72;
      case SpeechSpeed.normal:
        return 0.88;
      case SpeechSpeed.fast:
        return 1.05;
    }
  }

  String get label {
    switch (this) {
      case SpeechSpeed.slow:
        return 'Slow';
      case SpeechSpeed.normal:
        return 'Normal';
      case SpeechSpeed.fast:
        return 'Fast';
    }
  }
}

SpeechSpeed speechSpeedFromName(String? value) {
  return SpeechSpeed.values.firstWhere(
    (e) => e.name == value,
    orElse: () => SpeechSpeed.normal,
  );
}

enum TtsAvailability {
  ready,
  unsupported,
  missingLanguageData,
  needsGoogleTts,
  unknown,
}

extension TtsAvailabilityX on TtsAvailability {
  String get label {
    switch (this) {
      case TtsAvailability.ready:
        return 'Ready';
      case TtsAvailability.unsupported:
        return 'Unavailable';
      case TtsAvailability.missingLanguageData:
        return 'Missing voice data';
      case TtsAvailability.needsGoogleTts:
        return 'Install Google TTS';
      case TtsAvailability.unknown:
        return 'Unknown';
    }
  }
}
