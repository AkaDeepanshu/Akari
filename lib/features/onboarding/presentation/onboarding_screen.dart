import 'package:akari/app/theme/app_colors.dart';
import 'package:akari/app/widgets/akari_logo.dart';
import 'package:flutter/material.dart';

class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key, required this.onContinue});

  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(28, 40, 28, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AkariLogo(size: 80),
              const SizedBox(height: 20),
              Text(
                'Akari',
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 40),
              Text(
                'Learn a little Japanese\nevery time your phone wakes up.',
                style: theme.textTheme.headlineMedium?.copyWith(
                  height: 1.3,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'A calm Japanese card when your phone wakes up.',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: AppColors.inkMuted,
                ),
              ),
              const Spacer(),
              FilledButton(
                onPressed: onContinue,
                child: const Text('Get Started'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
