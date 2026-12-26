import 'package:akari/core/constants/platform_channels.dart';
import 'package:akari/core/utils/app_logger.dart';
import 'package:flutter/services.dart';

/// Asks native Android to refresh home-screen widget(s).
class HomeWidgetBridge {
  HomeWidgetBridge({MethodChannel? methodChannel})
    : _methods =
          methodChannel ?? const MethodChannel(PlatformChannels.screenWake);

  final MethodChannel _methods;

  Future<void> update() async {
    try {
      await _methods.invokeMethod<void>('updateHomeWidget');
    } on MissingPluginException {
      // no-op on non-Android
    } catch (e, st) {
      AppLogger.e('HomeWidget', e, st);
    }
  }
}
