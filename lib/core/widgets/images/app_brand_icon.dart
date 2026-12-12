import 'package:flutter/material.dart';

import '../../theming/app_colors_extension.dart';

class AppBrandIcon extends StatelessWidget {
  const AppBrandIcon({
    this.size = 72,
    this.borderRadius = 20,
    this.showShadow = true,
    super.key,
  });

  static const String assetPath = 'assets/icons/serv5_icon.png';

  final double size;
  final double borderRadius;
  final bool showShadow;

  @override
  Widget build(BuildContext context) {
    final AppColorsExtension colors = context.colors;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: colors.border.withValues(alpha: colors.isDark ? 0.35 : 0.7),
        ),
        boxShadow: showShadow
            ? <BoxShadow>[
                BoxShadow(
                  color: colors.shadow.withValues(
                    alpha: colors.isDark ? 0.35 : 0.12,
                  ),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(
          borderRadius > 1 ? borderRadius - 1 : borderRadius,
        ),
        child: Image.asset(
          assetPath,
          width: size,
          height: size,
          fit: BoxFit.cover,
        ),
      ),
    );
  }
}
