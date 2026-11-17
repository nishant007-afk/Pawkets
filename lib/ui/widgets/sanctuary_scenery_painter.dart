import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../../core/theme/game_theme.dart';

/// Draws a calm, organic atmospheric Botanical Sage sanctuary landscape
/// using smooth cubic-Bezier mist layers, soft radial light blooms,
/// and rounded botanical canopies (~18-22% opacity).
class SanctuarySceneryPainter {
  SanctuarySceneryPainter._();

  static void paintAtmosphere(
    Canvas canvas,
    Size size, {
    required bool isDark,
    required double phase,
    double horizonBias = 0.62,
    double opacityScale = 1.0,
    bool drawCanopies = true,
    bool drawMotes = true,
  }) {
    final w = size.width;
    final h = size.height;
    final wave = math.sin(phase * math.pi * 2);
    final drift = (phase - 0.5) * 10.0;
    final sage = isDark ? GameTheme.primaryLight : GameTheme.primary;
    final baseCanvas = GameTheme.canvasOf(isDark);

    // 1. Soft vertical atmospheric wash
    final skyPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          baseCanvas,
          sage.withValues(alpha: (isDark ? 0.06 : 0.05) * opacityScale),
          sage.withValues(alpha: (isDark ? 0.13 : 0.10) * opacityScale),
        ],
        stops: const [0.0, 0.52, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), skyPaint);

    // 2. Soft diffused radial glow (sun/moon aura without hard circles)
    final auraCenter = Offset(w * 0.78 + drift * 0.3, h * (horizonBias - 0.34));
    final auraRadius = w * 0.42;
    final auraPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          sage.withValues(alpha: (isDark ? 0.16 : 0.13) * opacityScale),
          sage.withValues(alpha: (isDark ? 0.05 : 0.04) * opacityScale),
          Colors.transparent,
        ],
        stops: const [0.0, 0.48, 1.0],
      ).createShader(Rect.fromCircle(center: auraCenter, radius: auraRadius));
    canvas.drawCircle(auraCenter, auraRadius, auraPaint);

    // Secondary soft warm-mist bloom on left
    final leftBloomCenter = Offset(w * 0.18 - drift * 0.25, h * (horizonBias - 0.24));
    final leftBloomPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          (isDark ? GameTheme.accentAmber : sage)
              .withValues(alpha: (isDark ? 0.07 : 0.08) * opacityScale),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: leftBloomCenter, radius: w * 0.32));
    canvas.drawCircle(leftBloomCenter, w * 0.32, leftBloomPaint);

    // 3. Distant organic misty ridge (smooth cubic Beziers)
    final farY = h * horizonBias;
    final farRidge = Path()
      ..moveTo(0, farY)
      ..cubicTo(
        w * 0.22,
        farY - 26 + wave * 2.5,
        w * 0.46,
        farY + 14 - wave * 2.0,
        w * 0.72,
        farY - 18 + wave * 2.0,
      )
      ..cubicTo(
        w * 0.86,
        farY - 32,
        w * 0.94,
        farY - 10,
        w,
        farY - 14,
      )
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      farRidge,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            sage.withValues(alpha: (isDark ? 0.12 : 0.11) * opacityScale),
            sage.withValues(alpha: (isDark ? 0.05 : 0.04) * opacityScale),
          ],
        ).createShader(Rect.fromLTWH(0, farY - 32, w, h - farY + 32)),
    );

    // 4. Organic rounded botanical canopies along the ridge (no rigid triangles)
    if (drawCanopies) {
      final canopyPaint = Paint()
        ..color = sage.withValues(alpha: (isDark ? 0.15 : 0.14) * opacityScale);

      void drawCanopyCluster(double cx, double cy, double r) {
        final path = Path()
          ..addOval(Rect.fromCircle(center: Offset(cx, cy), radius: r))
          ..addOval(Rect.fromCircle(center: Offset(cx - r * 0.72, cy + r * 0.28), radius: r * 0.72))
          ..addOval(Rect.fromCircle(center: Offset(cx + r * 0.76, cy + r * 0.32), radius: r * 0.68));
        canvas.drawPath(path, canopyPaint);
      }

      drawCanopyCluster(w * 0.10, farY + 4, 15);
      drawCanopyCluster(w * 0.24, farY - 4, 11);
      drawCanopyCluster(w * 0.84, farY - 6, 16);
      drawCanopyCluster(w * 0.94, farY + 3, 12);
    }

    // 5. Midground rolling meadow
    final midY = h * (horizonBias + 0.09);
    final midHill = Path()
      ..moveTo(0, midY + 8)
      ..cubicTo(
        w * 0.28,
        midY - 22 - wave * 1.5,
        w * 0.56,
        midY + 20 + wave * 1.5,
        w,
        midY - 12,
      )
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      midHill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            sage.withValues(alpha: (isDark ? 0.17 : 0.15) * opacityScale),
            sage.withValues(alpha: (isDark ? 0.09 : 0.08) * opacityScale),
          ],
        ).createShader(Rect.fromLTWH(0, midY - 22, w, h - midY + 22)),
    );

    // 6. Foreground gentle sanctuary slope
    final foreY = h * (horizonBias + 0.18);
    final foreHill = Path()
      ..moveTo(0, foreY - 6)
      ..cubicTo(
        w * 0.34,
        foreY + 18,
        w * 0.68,
        foreY - 20,
        w,
        foreY + 4,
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
            sage.withValues(alpha: (isDark ? 0.22 : 0.20) * opacityScale),
            sage.withValues(alpha: (isDark ? 0.14 : 0.12) * opacityScale),
          ],
        ).createShader(Rect.fromLTWH(0, foreY - 20, w, h - foreY + 20)),
    );

    // 7. Soft floating botanical motes
    if (drawMotes) {
      for (int i = 0; i < 6; i++) {
        final angle = phase * math.pi * 2 + (i * 1.15);
        final mx = (w * 0.12) + (i * w * 0.15) + math.cos(angle) * 7;
        final my = (h * (horizonBias - 0.26)) + math.sin(angle * 1.2) * 10;
        final r = 1.8 + (i % 2) * 0.9;
        canvas.drawCircle(
          Offset(mx, my),
          r,
          Paint()
            ..color = sage.withValues(
              alpha: ((isDark ? 0.28 : 0.22) + 0.06 * wave) * opacityScale,
            ),
        );
      }
    }
  }
}
