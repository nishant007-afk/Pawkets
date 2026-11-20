import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../../core/theme/game_theme.dart';

/// Draws a calm Botanical Sage sanctuary landscape that shifts naturally
/// between Day (Light Mode: soft sun + clouds) and Night (Dark Mode: crescent moon + stars),
/// with pine trees along the ridge and rolling sage hills.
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
    final drift = (phase - 0.5) * 14.0;
    final sage = isDark ? GameTheme.primaryLight : GameTheme.primary;
    final baseCanvas = GameTheme.canvasOf(isDark);
    final riseOffset = (1.0 - t) * 28.0;

    // 1. Day vs Night atmospheric wash
    final skyPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: isDark
            ? [
                baseCanvas,
                const Color(0xFF13201A).withValues(alpha: 0.85 * opacityScale),
                const Color(0xFF1B2E24).withValues(alpha: 0.75 * opacityScale),
                sage.withValues(alpha: 0.14 * opacityScale),
              ]
            : [
                baseCanvas,
                const Color(0xFFEAF2EC).withValues(alpha: 0.72 * opacityScale),
                sage.withValues(alpha: 0.09 * opacityScale),
                sage.withValues(alpha: 0.14 * opacityScale),
              ],
        stops: const [0.0, 0.36, 0.72, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), skyPaint);

    final farY = h * horizonBias + riseOffset;

    // 2. Day Sun / Night Crescent Moon high in sky
    final celestialCenter = Offset(w * 0.80, (farY * 0.30).clamp(24.0, farY - 52));
    final auraRadius = w * 0.34;
    canvas.drawCircle(
      celestialCenter,
      auraRadius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            (isDark ? const Color(0xFF9EB5A6) : GameTheme.accentAmber)
                .withValues(alpha: (isDark ? 0.12 : 0.11) * t * opacityScale),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: celestialCenter, radius: auraRadius)),
    );

    if (isDark) {
      // Soft Crescent Moon
      final moonPaint = Paint()
        ..color = const Color(0xFFE3ECE6).withValues(alpha: 0.38 * t * opacityScale);
      final moonPath = Path.combine(
        PathOperation.difference,
        Path()..addOval(Rect.fromCircle(center: celestialCenter, radius: 11)),
        Path()
          ..addOval(Rect.fromCircle(
            center: celestialCenter + const Offset(4.5, -3.5),
            radius: 10,
          )),
      );
      canvas.drawPath(moonPath, moonPaint);

      // Subtle quiet night stars high in sky
      final starPaint = Paint()
        ..color = const Color(0xFFD7E4DC).withValues(alpha: 0.28 * t * opacityScale);
      for (final pos in [
        Offset(w * 0.16, farY * 0.24),
        Offset(w * 0.34, farY * 0.18),
        Offset(w * 0.56, farY * 0.28),
        Offset(w * 0.66, farY * 0.16),
      ]) {
        if (pos.dy < farY - 34) {
          canvas.drawCircle(pos, 1.4, starPaint);
        }
      }
    } else {
      // Soft Warm Morning Sun Disc
      canvas.drawCircle(
        celestialCenter,
        12,
        Paint()
          ..color = const Color(0xFFE5BA5C).withValues(alpha: 0.32 * t * opacityScale),
      );
    }

    // 3. Soft minimal clouds HIGH in the sky (Day only, strictly above farY)
    if (drawClouds && !isDark) {
      final cloudPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.55 * t * opacityScale);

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
      drawSoftCloud(w * 0.56 - drift * 0.4, (farY * 0.24).clamp(14.0, farY - 58), 40);
    }

    // 4. Organic rounded evergreen silhouettes along the ridge with gentle wind sway
    if (drawTrees) {
      final treePaint = Paint()
        ..color = sage.withValues(alpha: (isDark ? 0.20 : 0.17) * t * opacityScale);

      void drawOrganicEvergreen(double tx, double baseY, double scale, double swayOffset) {
        final s = scale * (0.65 + 0.35 * t);
        final topX = tx + swayOffset * s;
        final tree = Path()
          ..moveTo(topX, baseY - 34 * s)
          ..cubicTo(
            topX + 7 * s, baseY - 26 * s,
            tx + 10 * s, baseY - 18 * s,
            tx + 8 * s, baseY - 14 * s,
          )
          ..cubicTo(
            tx + 13 * s, baseY - 10 * s,
            tx + 13 * s, baseY + 2 * s,
            tx + 9 * s, baseY + 4 * s,
          )
          ..lineTo(tx - 9 * s, baseY + 4 * s)
          ..cubicTo(
            tx - 13 * s, baseY + 2 * s,
            tx - 13 * s, baseY - 10 * s,
            tx - 8 * s, baseY - 14 * s,
          )
          ..cubicTo(
            tx - 10 * s, baseY - 18 * s,
            topX - 7 * s, baseY - 26 * s,
            topX, baseY - 34 * s,
          )
          ..close();
        canvas.drawPath(tree, treePaint);
      }

      drawOrganicEvergreen(w * 0.09, farY + 4, 0.88, wave * 1.1);
      drawOrganicEvergreen(w * 0.16, farY + 1, 1.08, -wave * 0.9);
      drawOrganicEvergreen(w * 0.82, farY - 2, 0.96, wave * 1.0);
      drawOrganicEvergreen(w * 0.90, farY + 2, 0.80, -wave * 0.8);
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
        ..color = sage.withValues(alpha: (isDark ? 0.11 : 0.09) * t * opacityScale),
    );

    // 6. Midground rolling sage meadow
    final midY = h * (horizonBias + 0.10) + riseOffset * 0.7;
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
        ..color = sage.withValues(alpha: (isDark ? 0.16 : 0.13) * t * opacityScale),
    );

    // 7. Foreground gentle sanctuary slope
    final foreY = h * (horizonBias + 0.20) + riseOffset * 0.4;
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
        ..color = sage.withValues(alpha: (isDark ? 0.22 : 0.18) * t * opacityScale),
    );

    // 8. Soft horizon mist band & gentle night fireflies
    final mistRect = Rect.fromLTWH(0, farY - 12, w, 46);
    canvas.drawRect(
      mistRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.transparent,
            (isDark ? const Color(0xFF22362B) : Colors.white)
                .withValues(alpha: (isDark ? 0.18 : 0.26) * t * opacityScale),
            Colors.transparent,
          ],
        ).createShader(mistRect),
    );

    if (isDark) {
      final fireflyGlow = Paint()
        ..color = const Color(0xFFE5BA5C).withValues(alpha: 0.26 * t * opacityScale);
      final fireflyCore = Paint()
        ..color = const Color(0xFFFEF08A).withValues(alpha: 0.65 * t * opacityScale);
      for (int i = 0; i < 4; i++) {
        final fx = w * (0.14 + i * 0.23) + math.sin(phase * math.pi * 2 + i) * 6;
        final fy = foreY + 4 + math.cos(phase * math.pi * 2 + i * 1.4) * 5;
        canvas.drawCircle(Offset(fx, fy), 5.0, fireflyGlow);
        canvas.drawCircle(Offset(fx, fy), 1.6, fireflyCore);
      }
    }
  }
}
