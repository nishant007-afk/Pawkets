import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../../core/theme/game_theme.dart';

/// Draws a calm Botanical Sage sanctuary landscape:
/// - Soft clouds floating high in the sky ABOVE the hills
/// - Subtle pine trees nestled along the distant ridge
/// - Smooth continuous rolling sage hills (~18% opacity)
class SanctuarySceneryPainter {
  SanctuarySceneryPainter._();

  static void paintAtmosphere(
    Canvas canvas,
    Size size, {
    required bool isDark,
    required double phase,
    double horizonBias = 0.62,
    double opacityScale = 1.0,
    bool drawTrees = true,
    bool drawClouds = true,
  }) {
    final w = size.width;
    final h = size.height;
    final wave = math.sin(phase * math.pi * 2);
    final drift = (phase - 0.5) * 14.0;
    final sage = isDark ? GameTheme.primaryLight : GameTheme.primary;
    final baseCanvas = GameTheme.canvasOf(isDark);

    // 1. Soft vertical atmospheric wash
    final skyPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          baseCanvas,
          sage.withValues(alpha: (isDark ? 0.05 : 0.04) * opacityScale),
          sage.withValues(alpha: (isDark ? 0.11 : 0.09) * opacityScale),
        ],
        stops: const [0.0, 0.55, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), skyPaint);

    // 2. Single subtle radial sky glow high above the ridge
    final auraCenter = Offset(w * 0.76, h * (horizonBias - 0.30).clamp(0.08, 0.45));
    final auraRadius = w * 0.42;
    canvas.drawCircle(
      auraCenter,
      auraRadius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            sage.withValues(alpha: (isDark ? 0.12 : 0.10) * opacityScale),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: auraCenter, radius: auraRadius)),
    );

    // 3. Soft minimal clouds HIGH in the sky (strictly above farY)
    final farY = h * horizonBias;
    if (drawClouds) {
      final cloudColor = (isDark ? GameTheme.primaryLight : Colors.white)
          .withValues(alpha: (isDark ? 0.08 : 0.55) * opacityScale);
      final cloudPaint = Paint()..color = cloudColor;

      void drawSoftCloud(double cx, double cy, double cw) {
        final r = cw * 0.22;
        final path = Path()
          ..addRRect(RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(cx, cy), width: cw, height: r * 1.4),
            Radius.circular(r),
          ))
          ..addOval(Rect.fromCircle(
            center: Offset(cx - cw * 0.16, cy - r * 0.45),
            radius: r * 0.85,
          ))
          ..addOval(Rect.fromCircle(
            center: Offset(cx + cw * 0.12, cy - r * 0.65),
            radius: r * 1.05,
          ));
        canvas.drawPath(path, cloudPaint);
      }

      drawSoftCloud(w * 0.22 + drift * 0.5, (farY * 0.36).clamp(18.0, farY - 48), 52);
      drawSoftCloud(w * 0.72 - drift * 0.4, (farY * 0.26).clamp(14.0, farY - 58), 42);
    }

    // 4. Pine trees standing along the distant ridge
    if (drawTrees) {
      final treePaint = Paint()
        ..color = sage.withValues(alpha: (isDark ? 0.18 : 0.16) * opacityScale);

      void drawPine(double tx, double baseY, double scale) {
        final tree = Path()
          ..moveTo(tx, baseY - 34 * scale)
          ..lineTo(tx + 9 * scale, baseY - 12 * scale)
          ..lineTo(tx - 9 * scale, baseY - 12 * scale)
          ..close()
          ..moveTo(tx, baseY - 22 * scale)
          ..lineTo(tx + 12 * scale, baseY + 4 * scale)
          ..lineTo(tx - 12 * scale, baseY + 4 * scale)
          ..close();
        canvas.drawPath(tree, treePaint);
      }

      drawPine(w * 0.09, farY + 4, 0.85);
      drawPine(w * 0.16, farY + 1, 1.05);
      drawPine(w * 0.82, farY - 2, 0.95);
      drawPine(w * 0.90, farY + 2, 0.78);
    }

    // 5. Distant smooth misty ridge
    final farRidge = Path()
      ..moveTo(0, farY + 6)
      ..cubicTo(
        w * 0.28,
        farY - 18 + wave * 1.8,
        w * 0.62,
        farY + 10 - wave * 1.4,
        w,
        farY - 10,
      )
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      farRidge,
      Paint()
        ..color = sage.withValues(alpha: (isDark ? 0.10 : 0.09) * opacityScale),
    );

    // 6. Midground rolling sage meadow
    final midY = h * (horizonBias + 0.10);
    final midHill = Path()
      ..moveTo(0, midY + 4)
      ..cubicTo(
        w * 0.32,
        midY - 18 - wave * 1.4,
        w * 0.66,
        midY + 14 + wave * 1.4,
        w,
        midY - 8,
      )
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      midHill,
      Paint()
        ..color = sage.withValues(alpha: (isDark ? 0.15 : 0.13) * opacityScale),
    );

    // 7. Foreground gentle sanctuary slope
    final foreY = h * (horizonBias + 0.20);
    final foreHill = Path()
      ..moveTo(0, foreY - 4)
      ..cubicTo(
        w * 0.36,
        foreY + 14,
        w * 0.72,
        foreY - 14,
        w,
        foreY + 4,
      )
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      foreHill,
      Paint()
        ..color = sage.withValues(alpha: (isDark ? 0.20 : 0.18) * opacityScale),
    );
  }
}
