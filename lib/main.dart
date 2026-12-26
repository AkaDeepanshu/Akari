import 'package:akari/app/app.dart';
import 'package:akari/app/app_controller.dart';
import 'package:akari/features/learning/presentation/lock_screen_card_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  final controller = await AppController.create();
  runApp(AkariApp(controller: controller));
}

/// Entrypoint used by Android [LockScreenLearningActivity].
@pragma('vm:entry-point')
void lockScreenMain() => runLockScreenApp();
