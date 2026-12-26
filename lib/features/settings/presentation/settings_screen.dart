import 'package:akari/app/app_controller.dart';
import 'package:akari/app/theme/app_colors.dart';
import 'package:akari/core/models/japanese_learning_item.dart';
import 'package:akari/core/models/speech_settings.dart';
import 'package:akari/features/settings/presentation/settings_troubleshooting_screen.dart';
import 'package:flutter/material.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final prefs = controller.preferences;
        final enabledTypes = prefs.enabledTypes;
        final needsPermissions = !controller.notificationsEnabled ||
            !controller.fullScreenIntentAllowed;

        return Scaffold(
          appBar: AppBar(title: const Text('Settings')),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
            children: [
              const _SectionTitle('Learning'),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Show on wake'),
                value: prefs.learningCardsEnabled,
                onChanged: controller.setLearningCardsEnabled,
              ),
              if (needsPermissions) ...[
                const SizedBox(height: 8),
                _CompactBanner(
                  message: 'Allow notifications for lock-screen cards.',
                  actionLabel: 'Fix permissions',
                  onAction: () async {
                    if (!controller.notificationsEnabled) {
                      await controller.openNotificationPermissionSettings();
                    } else {
                      await controller.openFullScreenIntentPermissionSettings();
                    }
                  },
                ),
              ],
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('How lock-screen cards work'),
                trailing: const Icon(Icons.chevron_right, size: 20),
                onTap: () => _showLockScreenHelp(context),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () => controller.previewLockScreenCard(),
                child: const Text('Preview lock-screen card'),
              ),
              const SizedBox(height: 28),
              const _SectionTitle('Pronunciation'),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Speak Japanese'),
                value: prefs.pronunciationEnabled,
                onChanged: controller.setPronunciationEnabled,
              ),
              const SizedBox(height: 12),
              Text('Speech speed', style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: SpeechSpeed.values.map((speed) {
                  final selected =
                      speechSpeedFromName(prefs.speechSpeed) == speed;
                  return ChoiceChip(
                    label: Text(speed.label),
                    selected: selected,
                    onSelected: (_) => controller.setSpeechSpeed(speed),
                  );
                }).toList(),
              ),
              const SizedBox(height: 28),
              const _SectionTitle('Level'),
              Wrap(
                spacing: 8,
                children: ['N5', 'N4', 'N3'].map((level) {
                  final selected = prefs.jlptLevel == level;
                  return ChoiceChip(
                    label: Text(level),
                    selected: selected,
                    onSelected: (_) => controller.setJlptLevel(level),
                  );
                }).toList(),
              ),
              const SizedBox(height: 28),
              const _SectionTitle('Card types'),
              ...LearningItemType.values.map((type) {
                return CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(type.label),
                  value: enabledTypes.contains(type),
                  onChanged: (value) =>
                      controller.setTypeEnabled(type, value ?? false),
                );
              }),
              const SizedBox(height: 28),
              const _SectionTitle('Online'),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Extra examples when online'),
                value: prefs.onlineEnrichmentEnabled,
                onChanged: controller.setOnlineEnrichmentEnabled,
              ),
              const SizedBox(height: 16),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Troubleshooting'),
                subtitle: const Text('Voice, dictionary, permissions'),
                trailing: const Icon(Icons.chevron_right, size: 20),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => SettingsTroubleshootingScreen(
                        controller: controller,
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _showLockScreenHelp(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.nightCard,
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Lock-screen cards',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              Text(
                'When enabled, Akari can show a learning card on your lock screen '
                'each time your phone wakes up — even if the app is closed.',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: 12),
              Text(
                'This uses a small background service and needs notification access. '
                'On Samsung, also allow full-screen notifications for Akari.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.mistMuted,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Tip: add the Akari home-screen widget for a card you can flip through anytime.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.mistMuted,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: Theme.of(
          context,
        ).textTheme.titleMedium?.copyWith(color: AppColors.mist),
      ),
    );
  }
}

class _CompactBanner extends StatelessWidget {
  const _CompactBanner({
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
      decoration: BoxDecoration(
        color: AppColors.accentSoft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.glassStroke),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(message, style: Theme.of(context).textTheme.bodyMedium),
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(actionLabel),
          ),
        ],
      ),
    );
  }
}
