import 'package:akari/app/theme/app_colors.dart';
import 'package:akari/core/models/speech_settings.dart';
import 'package:flutter/material.dart';

class PronunciationButton extends StatelessWidget {
  const PronunciationButton({
    super.key,
    required this.enabled,
    required this.availability,
    required this.onSpeak,
    this.compact = false,
  });

  final bool enabled;
  final TtsAvailability availability;
  final VoidCallback onSpeak;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final ready = enabled && availability == TtsAvailability.ready;
    final label = ready
        ? 'Listen'
        : switch (availability) {
            TtsAvailability.missingLanguageData => 'Install Japanese voice',
            TtsAvailability.needsGoogleTts => 'Install Google TTS',
            TtsAvailability.unsupported => 'Pronunciation unavailable',
            _ => 'Loading voice…',
          };

    return Material(
      color: ready
          ? AppColors.jade.withValues(alpha: 0.15)
          : AppColors.nightCard,
      borderRadius: BorderRadius.circular(compact ? 12 : 14),
      child: InkWell(
        onTap: ready
            ? onSpeak
            : (availability == TtsAvailability.missingLanguageData ||
                  availability == TtsAvailability.needsGoogleTts)
            ? onSpeak
            : null,
        borderRadius: BorderRadius.circular(compact ? 12 : 14),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 10 : 14,
            vertical: compact ? 8 : 10,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.volume_up_rounded,
                size: compact ? 18 : 22,
                color: ready ? AppColors.jade : AppColors.mistSoft,
              ),
              if (!compact) ...[
                const SizedBox(width: 8),
                Text(
                  label,
                  style: TextStyle(
                    color: ready ? AppColors.jade : AppColors.mistSoft,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
