import 'package:flutter/foundation.dart';

/// Lightweight debug logging. Silent in release builds.
final class AppLogger {
  const AppLogger._();

  static void d(String tag, String message) {
    if (kDebugMode) {
      debugPrint('[$tag] $message');
    }
  }

  static void e(String tag, Object error, [StackTrace? stackTrace]) {
    if (kDebugMode) {
      debugPrint('[$tag] ERROR: $error');
      if (stackTrace != null) {
        debugPrint('$stackTrace');
      }
    }
  }
}
