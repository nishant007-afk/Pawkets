import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../../core/theme/game_theme.dart';

/// Draws a calm Botanical Sage sanctuary landscape with an actual warm Sun (or Crescent Moon
/// & stars at night), fluffy multi-puff clouds, layered botanical trees, and rolling sage hills.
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
    final drift = (phase - 0.5) * 16.0;
    final sage = isDark ? GameTheme.primaryLight : GameTheme.primary;
    final baseCanvas = GameTheme.canvasOf(isDark);
    final riseOffset = (1.0 - t) * 18.0;

    // 1. Atmospheric Sky Wash
    final skyPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: isDark
            ? [
                const Color(0xFF0E1612),
                const Color(0xFF15241C).withValues(alpha: 0.92 * opacityScale),
                baseCanvas,
              ]
            : [
                const Color(0xFFDCEEE2).withValues(alpha: 0.95 * opacityScale),
                const Color(0xFFEAF3EC).withValues(alpha: 0.80 * opacityScale),
                baseCanvas,
              ],
        stops: const [0.0, 0.52, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), skyPaint);

    final farY = h * horizonBias + riseOffset;

    // 2. Actual Sun (Light) / Crescent Moon & Stars (Dark) in upper sky
    final celestialCenter = Offset(
      w * 0.18,
      (farY * 0.44).clamp(58.0, farY - 34),
    );
    final haloRadius = w * 0.26;
    canvas.drawCircle(
      celestialCenter,
      haloRadius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            (isDark ? const Color(0xFF9EB5A6) : const Color(0xFFF6D57E))
                .withValues(alpha: (isDark ? 0.18 : 0.34) * t * opacityScale),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: celestialCenter, radius: haloRadius)),
    );

    if (isDark) {
      final moonPaint = Paint()
        ..color = const Color(0xFFE6EFE9).withValues(alpha: 0.58 * t * opacityScale);
      final moonPath = Path.combine(
        PathOperation.difference,
        Path()..addOval(Rect.fromCircle(center: celestialCenter, radius: 13)),
        Path()
          ..addOval(Rect.fromCircle(
            center: celestialCenter + const Offset(5.0, -3.5),
            radius: 11.5,
          )),
      );
      canvas.drawPath(moonPath, moonPaint);

      final starPaint = Paint()
        ..color = const Color(0xFFE2EDE6).withValues(alpha: 0.45 * t * opacityScale);
      for (final pos in [
        Offset(w * 0.42, farY * 0.18),
        Offset(w * 0.32, farY * 0.15),
        Offset(w * 0.52, farY * 0.25),
        Offset(w * 0.66, farY * 0.14),
      ]) {
        if (pos.dy < farY - 32) {
          canvas.drawCircle(pos, 1.5, starPaint);
        }
      }
    } else {
      // Soft outer sun ring + warm golden sun disc
      canvas.drawCircle(
        celestialCenter,
        20,
        Paint()
          ..color = const Color(0xFFF4C95D).withValues(alpha: 0.24 * t * opacityScale),
      );
      canvas.drawCircle(
        celestialCenter,
        13.5,
        Paint()
          ..color = const Color(0xFFF2BE49).withValues(alpha: 0.85 * t * opacityScale),
      );
    }

    // 3. Actual Fluffy Multi-Puff Clouds (Light Mode)
    if (drawClouds && !isDark) {
      final cloudPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.82 * t * opacityScale);

      void drawFluffyCloud(double cx, double cy, double s) {
        final path = Path()
          ..addRRect(RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(cx, cy + 4 * s), width: 54 * s, height: 18 * s),
            Radius.circular(9 * s),
          ))
          ..addOval(Rect.fromCircle(center: Offset(cx - 12 * s, cy - 1 * s), radius: 11 * s))
          ..addOval(Rect.fromCircle(center: Offset(cx + 2 * s, cy - 6 * s), radius: 14 * s))
          ..addOval(Rect.fromCircle(center: Offset(cx + 15 * s, cy), radius: 10 * s));
        canvas.drawPath(path, cloudPaint);
      }

      drawFluffyCloud(w * 0.44 + drift * 0.6, (farY * 0.48).clamp(56.0, farY - 28), 1.05);
      drawFluffyCloud(w * 0.68 - drift * 0.4, (farY * 0.36).clamp(44.0, farY - 38), 0.82);
    }

    // 4. Layered Botanical Pine / Cypress Trees along the ridge
    if (drawTrees) {
      final treeBack = Paint()
        ..color = sage.withValues(alpha: (isDark ? 0.26 : 0.22) * t * opacityScale);
      final treeFront = Paint()
        ..color = sage.withValues(alpha: (isDark ? 0.34 : 0.30) * t * opacityScale);

      void drawBotanicalPine(double tx, double baseY, double s, double sway, Paint p) {
        final topX = tx + sway * s;
        // Subtle bark trunk
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(tx, baseY + 3 * s), width: 3.2 * s, height: 11 * s),
            Radius.circular(1.5 * s),
          ),
          Paint()..color = const Color(0xFF5C4B3B).withValues(alpha: (isDark ? 0.34 : 0.24) * t * opacityScale),
        );
        // Smooth tapered botanical evergreen silhouette (no stacked circles)
        final tree = Path()
          ..moveTo(topX, baseY - 40 * s)
          ..cubicTo(topX + 5 * s, baseY - 30 * s, tx + 9 * s, baseY - 22 * s, tx + 7.5 * s, baseY - 19 * s)
          ..cubicTo(tx + 12.5 * s, baseY - 13 * s, tx + 13.5 * s, baseY - 5 * s, tx + 10.5 * s, baseY - 3 * s)
          ..cubicTo(tx + 15 * s, baseY + 1 * s, tx + 14 * s, baseY + 4 * s, tx + 8 * s, baseY + 4 * s)
          ..lineTo(tx - 8 * s, baseY + 4 * s)
          ..cubicTo(tx - 14 * s, baseY + 4 * s, tx - 15 * s, baseY + 1 * s, tx - 10.5 * s, baseY - 3 * s)
          ..cubicTo(tx - 13.5 * s, baseY - 5 * s, tx - 12.5 * s, baseY - 13 * s, tx - 7.5 * s, baseY - 19 * s)
          ..cubicTo(tx - 9 * s, baseY - 22 * s, topX - 5 * s, baseY - 30 * s, topX, baseY - 40 * s)
          ..close();
        canvas.drawPath(tree, p);
      }

      drawBotanicalPine(w * 0.08, farY + 4, 0.92, wave * 1.0, treeBack);
      drawBotanicalPine(w * 0.16, farY + 2, 1.15, -wave * 0.8, treeFront);
      drawBotanicalPine(w * 0.25, farY + 7, 0.78, wave * 0.7, treeBack);
      drawBotanicalPine(w * 0.76, farY + 4, 0.84, -wave * 0.8, treeBack);
      drawBotanicalPine(w * 0.85, farY + 1, 1.12, wave * 1.0, treeFront);
      drawBotanicalPine(w * 0.93, farY + 6, 0.82, -wave * 0.7, treeBack);
    }

    // 5. Two Smooth Gradient-Shaded Rolling Sage Hills
    final farHill = Path()
      ..moveTo(0, farY + 10)
      ..cubicTo(
        w * 0.30,
        farY - 20 + wave * 1.2,
        w * 0.68,
        farY + 14 - wave * 1.0,
        w,
        farY - 10,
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
            sage.withValues(alpha: (isDark ? 0.18 : 0.15) * t * opacityScale),
            sage.withValues(alpha: (isDark ? 0.06 : 0.05) * t * opacityScale),
          ],
        ).createShader(Rect.fromLTWH(0, farY - 24, w, h - farY + 24)),
    );

    final foreY = h * (horizonBias + 0.14) + riseOffset * 0.5;
    final foreHill = Path()
      ..moveTo(0, foreY - 6)
      ..cubicTo(
        w * 0.36,
        foreY + 16,
        w * 0.74,
        foreY - 18,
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
            sage.withValues(alpha: (isDark ? 0.24 : 0.21) * t * opacityScale),
            baseCanvas.withValues(alpha: 0.95),
          ],
        ).createShader(Rect.fromLTWH(0, foreY - 22, w, h - foreY + 22)),
    );
  }
}
