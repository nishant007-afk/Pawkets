import 'package:flutter/material.dart';

import 'pawkets_mascot.dart';

/// The official brand insignia for Pawkets.
/// Displays the recognizable Botanical Sage mascot (Pip) inside a calm squircle badge.
class PawketsBrandLogo extends StatelessWidget {
  final double size;
  final double? borderRadius;
  final bool showShadow;
  final Color? primaryColor;
  final Color? secondaryColor;
  final Color iconColor;

  const PawketsBrandLogo({
    super.key,
    this.size = 88.0,
    this.borderRadius,
    this.showShadow = true,
    this.primaryColor,
    this.secondaryColor,
    this.iconColor = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveRadius = borderRadius ?? (size * 0.25);
    final topColor = primaryColor ?? const Color(0xFF6CA17B);
    final botColor = secondaryColor ?? const Color(0xFF355D41);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(effectiveRadius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [topColor, botColor],
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.28),
          width: size > 40 ? 1.5 : 1.0,
        ),
        boxShadow: showShadow
            ? [
                BoxShadow(
                  color: const Color(0xFF355D41).withValues(alpha: 0.25),
                  blurRadius: size * 0.28,
                  offset: Offset(0, size * 0.10),
                ),
              ]
            : null,
      ),
      child: Center(
        child: PawketsMascot(
          size: size * 0.82,
          mood: MascotMood.calm,
          animate: false,
        ),
      ),
    );
  }
}
