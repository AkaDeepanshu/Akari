import 'dart:async';

import 'package:akari/core/constants/platform_channels.dart';
import 'package:akari/core/utils/app_logger.dart';
import 'package:flutter/services.dart';

/// Flutter-facing bridge for Android lock-screen wake cards.
class ScreenWakeService {
  ScreenWakeService({MethodChannel? methodChannel, EventChannel? eventChannel})
    : _methods =
          methodChannel ?? const MethodChannel(PlatformChannels.screenWake),
      _events =
          eventChannel ??
          const EventChannel('${PlatformChannels.screenWake}/events');

  final MethodChannel _methods;
  final EventChannel _events;
  StreamSubscription<dynamic>? _subscription;

  Stream<void> get onScreenOn => _events.receiveBroadcastStream().map((_) {});

  Future<void> setEnabled(bool enabled) async {
    try {
      await _methods.invokeMethod<void>('setEnabled', {'enabled': enabled});
      AppLogger.d('ScreenWake', 'setEnabled=$enabled');
    } on MissingPluginException {
      AppLogger.d('ScreenWake', 'Plugin unavailable on this platform');
    } catch (e, st) {
      AppLogger.e('ScreenWake', e, st);
    }
  }

  Future<bool> isAvailable() async {
    try {
      final result = await _methods.invokeMethod<bool>('isAvailable');
      return result ?? false;
    } on MissingPluginException {
      return false;
    } catch (e, st) {
      AppLogger.e('ScreenWake', e, st);
      return false;
    }
  }

  Future<bool> isLockScreenPresentationAvailable() async {
    try {
      final result = await _methods.invokeMethod<bool>(
        'isLockScreenPresentationAvailable',
      );
      return result ?? false;
    } on MissingPluginException {
      return false;
    } catch (e, st) {
      AppLogger.e('ScreenWake', e, st);
      return false;
    }
  }

  Future<bool> canDrawOverlays() async {
    try {
      final result = await _methods.invokeMethod<bool>('canDrawOverlays');
      return result ?? false;
    } on MissingPluginException {
      return false;
    } catch (e, st) {
      AppLogger.e('ScreenWake', e, st);
      return false;
    }
  }

  Future<void> openOverlaySettings() async {
    try {
      await _methods.invokeMethod<void>('openOverlaySettings');
    } on MissingPluginException {
      // no-op
    } catch (e, st) {
      AppLogger.e('ScreenWake', e, st);
    }
  }

  Future<bool> canUseFullScreenIntent() async {
    try {
      final result = await _methods.invokeMethod<bool>(
        'canUseFullScreenIntent',
      );
      return result ?? true;
    } on MissingPluginException {
      return true;
    } catch (e, st) {
      AppLogger.e('ScreenWake', e, st);
      return true;
    }
  }

  Future<void> openFullScreenIntentSettings() async {
    try {
      await _methods.invokeMethod<void>('openFullScreenIntentSettings');
    } on MissingPluginException {
      // no-op
    } catch (e, st) {
      AppLogger.e('ScreenWake', e, st);
    }
  }

  Future<bool> areNotificationsEnabled() async {
    try {
      final result = await _methods.invokeMethod<bool>(
        'areNotificationsEnabled',
      );
      return result ?? false;
    } on MissingPluginException {
      return false;
    } catch (e, st) {
      AppLogger.e('ScreenWake', e, st);
      return false;
    }
  }

  Future<void> openNotificationSettings() async {
    try {
      await _methods.invokeMethod<void>('openNotificationSettings');
    } on MissingPluginException {
      // no-op
    } catch (e, st) {
      AppLogger.e('ScreenWake', e, st);
    }
  }

  Future<bool> requestNotificationPermission() async {
    try {
      final result = await _methods.invokeMethod<bool>(
        'requestNotificationPermission',
      );
      return result ?? false;
    } on MissingPluginException {
      return false;
    } catch (e, st) {
      AppLogger.e('ScreenWake', e, st);
      return false;
    }
  }

  Future<bool> showLockScreenCard() async {
    try {
      final result = await _methods.invokeMethod<bool>('showLockScreenCard');
      return result ?? false;
    } on MissingPluginException {
      return false;
    } catch (e, st) {
      AppLogger.e('ScreenWake', e, st);
      return false;
    }
  }

  Future<String?> takePendingItemId() async {
    try {
      return await _methods.invokeMethod<String>('takePendingItemId');
    } on MissingPluginException {
      return null;
    } catch (e, st) {
      AppLogger.e('ScreenWake', e, st);
      return null;
    }
  }

  void listen(void Function() onWake) {
    _subscription?.cancel();
    _subscription = onScreenOn.listen(
      (_) {
        AppLogger.d('ScreenWake', 'screen_on event');
        onWake();
      },
      onError: (Object e, StackTrace st) {
        AppLogger.e('ScreenWake', e, st);
      },
    );
  }

  Future<void> dispose() async {
    await _subscription?.cancel();
    _subscription = null;
  }
}
