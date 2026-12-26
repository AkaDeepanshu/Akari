import 'package:akari/app/app_controller.dart';
import 'package:akari/app/theme/app_colors.dart';
import 'package:akari/core/models/speech_settings.dart';
import 'package:flutter/material.dart';

/// Technical status and fixes — kept off the main settings page.
class SettingsTroubleshootingScreen extends StatelessWidget {
  const SettingsTroubleshootingScreen({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final tts = controller.ttsAvailability;

        return Scaffold(
          appBar: AppBar(title: const Text('Troubleshooting')),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
            children: [
              Text(
                'Status',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              _DiagRow(
                label: 'Dictionary',
                value: controller.dictionary.isReady ? 'Ready' : 'Not ready',
              ),
              _DiagRow(
                label: 'Online examples',
                value: controller.jotobaStatusLabel,
              ),
              _DiagRow(label: 'Japanese voice', value: tts.label),
              _DiagRow(
                label: 'Wake service',
                value: controller.screenWakeAvailable
                    ? 'Available'
                    : 'Unavailable',
              ),
              _DiagRow(
                label: 'Notifications',
                value: controller.notificationsEnabled ? 'On' : 'Off',
              ),
              _DiagRow(
                label: 'Full-screen alerts',
                value: controller.fullScreenIntentAllowed ? 'On' : 'Off',
              ),
              if (controller.poolStats.totalEligible > 0)
                _DiagRow(
                  label: 'Words in pool',
                  value: '${controller.poolStats.totalEligible}',
                ),
              const SizedBox(height: 20),
              if (tts != TtsAvailability.ready) ...[
                Text(
                  'Voice',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  tts == TtsAvailability.needsGoogleTts
                      ? 'Install Google Text-to-Speech for Japanese pronunciation.'
                      : tts == TtsAvailability.missingLanguageData
                      ? 'Download the Japanese voice pack in your TTS settings.'
                      : 'Check your device text-to-speech settings.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.mistMuted,
                  ),
                ),
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: () => controller.openTtsSettings(),
                  child: Text(
                    tts == TtsAvailability.needsGoogleTts
                        ? 'Install Google TTS'
                        : tts == TtsAvailability.missingLanguageData
                        ? 'Download Japanese voice'
                        : 'Open TTS settings',
                  ),
                ),
                const SizedBox(height: 24),
              ],
              if (!controller.notificationsEnabled ||
                  !controller.fullScreenIntentAllowed) ...[
                Text(
                  'Lock-screen cards',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                if (!controller.notificationsEnabled)
                  OutlinedButton(
                    onPressed: () =>
                        controller.openNotificationPermissionSettings(),
                    child: const Text('Allow notifications'),
                  ),
                if (!controller.fullScreenIntentAllowed) ...[
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: () =>
                        controller.openFullScreenIntentPermissionSettings(),
                    child: const Text('Allow full-screen alerts'),
                  ),
                ],
                const SizedBox(height: 24),
              ],
              TextButton(
                onPressed: () => controller.refreshDiagnostics(),
                child: const Text('Refresh status'),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _DiagRow extends StatelessWidget {
  const _DiagRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: Theme.of(context).textTheme.bodyLarge),
          ),
          Text(
            value,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: AppColors.mistMuted),
          ),
        ],
      ),
    );
  }
}
