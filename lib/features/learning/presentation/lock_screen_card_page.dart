import 'package:akari/app/theme/app_colors.dart';
import 'package:akari/app/theme/app_theme.dart';
import 'package:akari/core/models/japanese_learning_item.dart';
import 'package:akari/features/learning/presentation/widgets/learning_card_view.dart';
import 'package:flutter/material.dart';

/// In-app preview of the lock-screen card layout (native Activity is used on-device).
class LockScreenCardPreviewPage extends StatelessWidget {
  const LockScreenCardPreviewPage({super.key, required this.item});

  final JapaneseLearningItem item;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light().copyWith(
        scaffoldBackgroundColor: Colors.transparent,
      ),
      home: Scaffold(
        backgroundColor: Colors.transparent,
        body: Center(child: LearningCardView(item: item, compact: true)),
      ),
    );
  }
}

/// Kept as a no-op entry so older installs don't crash if referenced.
void runLockScreenApp() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    const MaterialApp(
      home: Scaffold(
        backgroundColor: Colors.transparent,
        body: Center(
          child: Text(
            'Use the native lock-screen card.',
            style: TextStyle(color: AppColors.ink),
          ),
        ),
      ),
    ),
  );
}
