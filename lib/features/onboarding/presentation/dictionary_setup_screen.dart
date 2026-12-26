import 'package:akari/app/theme/app_colors.dart';
import 'package:flutter/material.dart';

class DictionarySetupScreen extends StatelessWidget {
  const DictionarySetupScreen({
    super.key,
    this.error,
    this.onRetry,
    this.onContinueWithout,
  });

  final String? error;
  final VoidCallback? onRetry;
  final VoidCallback? onContinueWithout;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasError = error != null;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(28, 48, 28, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                hasError ? 'Almost there' : 'Getting ready',
                style: theme.textTheme.headlineMedium,
              ),
              const SizedBox(height: 16),
              Text(
                hasError
                    ? 'We couldn\'t finish setting up offline words.'
                    : 'Preparing your offline word library…',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: AppColors.inkMuted,
                ),
              ),
              const Spacer(),
              if (!hasError) ...[
                const Center(child: CircularProgressIndicator()),
                const SizedBox(height: 24),
                Center(
                  child: Text(
                    'First launch may take a moment.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppColors.mistMuted,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ] else ...[
                if (error != null && error!.isNotEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.accentSoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'Something went wrong. You can retry or continue with a smaller word set.',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                const SizedBox(height: 20),
                FilledButton(onPressed: onRetry, child: const Text('Try again')),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: onContinueWithout,
                  child: const Text('Continue anyway'),
                ),
              ],
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
