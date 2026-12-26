import 'package:flutter/material.dart';

/// Lantern Night — deep teal ink, jade glow, coral spark.
abstract final class AppColors {
  static const nightDeep = Color(0xFF061018);
  static const nightMid = Color(0xFF0C1F2E);
  static const nightCard = Color(0xFF143047);
  static const jade = Color(0xFF2FE0C0);
  static const jadeDim = Color(0xFF1A9B88);
  static const coral = Color(0xFFFF5E4D);
  static const gold = Color(0xFFF0C75E);
  static const mist = Color(0xFFE8F2F7);
  static const mistMuted = Color(0xFF8BA7B8);
  static const mistSoft = Color(0xFF5E7A8C);
  static const glassStroke = Color(0x33E8F2F7);

  // Back-compat aliases used across older screens.
  static const ink = mist;
  static const inkMuted = mistMuted;
  static const inkSoft = mistSoft;
  static const paper = nightDeep;
  static const paperElevated = nightCard;
  static const line = glassStroke;
  static const accent = jade;
  static const accentSoft = Color(0x332FE0C0);
  static const success = jadeDim;
}
