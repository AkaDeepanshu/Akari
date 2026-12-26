import 'package:akari/app/app_controller.dart';
import 'package:akari/app/theme/app_colors.dart';
import 'package:akari/core/models/speech_settings.dart';
import 'package:akari/features/dictionary/presentation/dictionary_search_screen.dart';
import 'package:akari/features/learning/presentation/widgets/learning_card_view.dart';
import 'package:akari/features/learning/presentation/word_detail_screen.dart';
import 'package:akari/features/settings/presentation/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final item = controller.currentItem;

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final current = controller.currentItem ?? item;
        return Scaffold(
          body: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF081621),
                  AppColors.nightDeep,
                  Color(0xFF040B12),
                ],
              ),
            ),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 18, 24, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'AKARI',
                                style: GoogleFonts.outfit(
                                  fontSize: 34,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 2,
                                  color: AppColors.mist,
                                  height: 1,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'One Japanese moment at a time.',
                                style: GoogleFonts.outfit(
                                  fontSize: 15,
                                  color: AppColors.mistMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Settings',
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    SettingsScreen(controller: controller),
                              ),
                            );
                          },
                          icon: const Icon(
                            Icons.tune_rounded,
                            color: AppColors.mist,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 28),
                    Expanded(
                      child: current != null
                          ? TweenAnimationBuilder<double>(
                              tween: Tween(begin: 0.92, end: 1),
                              duration: const Duration(milliseconds: 420),
                              curve: Curves.easeOutBack,
                              builder: (context, scale, child) {
                                return Transform.scale(
                                  scale: scale,
                                  child: child,
                                );
                              },
                              child: LearningCardView(
                                item: current,
                                showSpeaker: true,
                                speakerEnabled:
                                    controller.preferences.pronunciationEnabled &&
                                    (controller.ttsAvailability ==
                                            TtsAvailability.ready ||
                                        controller.ttsAvailability ==
                                            TtsAvailability.needsGoogleTts ||
                                        controller.ttsAvailability ==
                                            TtsAvailability.missingLanguageData),
                                onSpeak: () =>
                                    controller.speakCurrentItem(current),
                                onTap: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => WordDetailScreen(
                                        item: current,
                                        controller: controller,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            )
                          : const Center(
                              child: CircularProgressIndicator(
                                color: AppColors.jade,
                              ),
                            ),
                    ),
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: controller.poolEmpty
                          ? null
                          : () => controller.showNextCard(),
                      child: const Text('Next spark'),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => DictionarySearchScreen(
                              controller: controller,
                            ),
                          ),
                        );
                      },
                      child: const Text('Browse dictionary'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
