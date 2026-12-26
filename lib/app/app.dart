import 'package:akari/app/app_controller.dart';
import 'package:akari/app/theme/app_theme.dart';
import 'package:akari/features/home/presentation/home_screen.dart';
import 'package:akari/features/onboarding/presentation/dictionary_setup_screen.dart';
import 'package:akari/features/onboarding/presentation/onboarding_screen.dart';
import 'package:flutter/material.dart';

class AkariApp extends StatefulWidget {
  const AkariApp({super.key, required this.controller});

  final AppController controller;

  @override
  State<AkariApp> createState() => _AkariAppState();
}

class _AkariAppState extends State<AkariApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      widget.controller.syncFromPlatform();
      widget.controller.refreshDiagnostics();
      widget.controller.prefetchUpcomingEnrichment();
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    return MaterialApp(
      title: 'Akari',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: AnimatedBuilder(
        animation: controller,
        builder: (context, _) {
          switch (controller.phase) {
            case AppBootstrapPhase.loading:
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            case AppBootstrapPhase.onboarding:
              return OnboardingScreen(
                onContinue: controller.completeOnboarding,
              );
            case AppBootstrapPhase.dictionarySetup:
              return const DictionarySetupScreen();
            case AppBootstrapPhase.dictionaryError:
              return DictionarySetupScreen(
                error: controller.dictionaryError ?? 'Unknown error',
                onRetry: controller.retryDictionary,
                onContinueWithout: controller.continueWithoutDictionary,
              );
            case AppBootstrapPhase.ready:
              return HomeScreen(controller: controller);
          }
        },
      ),
    );
  }
}
