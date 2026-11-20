import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../../core/theme/game_theme.dart';

/// Draws a clean, serene Botanical Sage atmospheric backdrop for Auth & Home:
/// luminous sky gradient, soft diffused sun/moon glow, and two silky rolling hills.
class SanctuarySceneryPainter {
  SanctuarySceneryPainter._();

  static void paintAtmosphere(
    Canvas canvas,
    Size size, {
    required bool isDark,
    required double phase,
    double horizonBias = 0.62,
    double opacityScale = 1.0,
    double reveal = 1.0,
    bool drawTrees = true,
    bool drawClouds = true,
  }) {
    final w = size.width;
    final h = size.height;
    final t = reveal.clamp(0.0, 1.0);
    final wave = math.sin(phase * math.pi * 2);
    final sage = isDark ? GameTheme.primaryLight : GameTheme.primary;
    final baseCanvas = GameTheme.canvasOf(isDark);
    final riseOffset = (1.0 - t) * 20.0;

    // 1. Clean atmospheric sky wash
    final skyPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: isDark
            ? [
                const Color(0xFF0E1411),
                const Color(0xFF14211A).withValues(alpha: 0.92 * opacityScale),
                baseCanvas,
              ]
            : [
                const Color(0xFFE3EFE6).withValues(alpha: 0.90 * opacityScale),
                const Color(0xFFEDF4EE).withValues(alpha: 0.70 * opacityScale),
                baseCanvas,
              ],
        stops: const [0.0, 0.48, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), skyPaint);

    final farY = h * horizonBias + riseOffset;

    // 2. Soft diffused sun/moon glow (no harsh disc or distracting dots)
    final glowCenter = Offset(w * 0.78, (farY * 0.34).clamp(28.0, farY - 36));
    final glowRadius = w * 0.48;
    canvas.drawCircle(
      glowCenter,
      glowRadius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            (isDark ? const Color(0xFF73A983) : const Color(0xFFF3D58D))
                .withValues(alpha: (isDark ? 0.16 : 0.24) * t * opacityScale),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: glowCenter, radius: glowRadius)),
    );

    if (isDark) {
      final moonPaint = Paint()
        ..color = const Color(0xFFE3ECE6).withValues(alpha: 0.30 * t * opacityScale);
      final moonCenter = Offset(w * 0.80, (farY * 0.28).clamp(24.0, farY - 48));
      final moonPath = Path.combine(
        PathOperation.difference,
        Path()..addOval(Rect.fromCircle(center: moonCenter, radius: 10)),
        Path()..addOval(Rect.fromCircle(center: moonCenter + const Offset(4.2, -3.2), radius: 9)),
      );
      canvas.drawPath(moonPath, moonPaint);
    }

    // 3. Soft drifting clouds (very subtle, wide, pill-free)
    if (drawClouds && !isDark) {
      final drift = (phase - 0.5) * 10.0;
      final cloudPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.42 * t * opacityScale);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(w * 0.24 + drift, (farY * 0.36).clamp(22.0, farY - 40)),
          width: 76,
          height: 22,
        ),
        cloudPaint,
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(w * 0.58 - drift * 0.6, (farY * 0.22).clamp(16.0, farY - 50)),
          width: 56,
          height: 16,
        ),
        cloudPaint,
      );
    }

    // 4. Two smooth, wide, gradient-shaded rolling hills (clean modern silhouette)
    final farHill = Path()
      ..moveTo(0, farY + 12)
      ..cubicTo(
        w * 0.30,
        farY - 24 + wave * 1.4,
        w * 0.68,
        farY + 16 - wave * 1.2,
        w,
        farY - 12,
      )
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();

    canvas.drawPath(
      farHill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            sage.withValues(alpha: (isDark ? 0.14 : 0.12) * t * opacityScale),
            sage.withValues(alpha: (isDark ? 0.04 : 0.03) * t * opacityScale),
          ],
        ).createShader(Rect.fromLTWH(0, farY - 28, w, h - farY + 28)),
    );

    final foreY = h * (horizonBias + 0.14) + riseOffset * 0.5;
    final foreHill = Path()
      ..moveTo(0, foreY - 6)
      ..cubicTo(
        w * 0.36,
        foreY + 18,
        w * 0.74,
        foreY - 20,
        w,
        foreY + 6,
      )
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();

    canvas.drawPath(
      foreHill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            sage.withValues(alpha: (isDark ? 0.20 : 0.17) * t * opacityScale),
            baseCanvas.withValues(alpha: 0.95),
          ],
        ).createShader(Rect.fromLTWH(0, foreY - 24, w, h - foreY + 24)),
    );
  }
}
