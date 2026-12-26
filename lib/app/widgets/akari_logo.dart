import 'package:flutter/material.dart';

/// In-app Akari mark — badge uses teal tile; mark uses teal glyph on dark.
class AkariLogo extends StatelessWidget {
  const AkariLogo({
    super.key,
    this.size = 72,
    this.variant = AkariLogoVariant.badge,
    this.borderRadius = 20,
  });

  final double size;
  final AkariLogoVariant variant;
  final double borderRadius;

  static const _badgeAsset = 'assets/icons/akari_icon_black_on_teal.png';
  static const _markAsset = 'assets/icons/akari_icon_teal_on_black.png';

  @override
  Widget build(BuildContext context) {
    final asset = switch (variant) {
      AkariLogoVariant.badge => _badgeAsset,
      AkariLogoVariant.mark => _markAsset,
    };

    final image = Image.asset(
      asset,
      width: size,
      height: size,
      fit: BoxFit.contain,
    );

    if (variant == AkariLogoVariant.badge) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: image,
      );
    }

    return image;
  }
}

enum AkariLogoVariant {
  /// Black あ on jade tile — stands out on dark UI surfaces.
  badge,

  /// Jade あ on black — matches the launcher icon.
  mark,
}
