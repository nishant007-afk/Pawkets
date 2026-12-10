import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../models/pet.dart';
import '../../core/constants/game_constants.dart';

class PetPainter extends CustomPainter {
  final PetSpecies species;
  final PetStage stage;
  final double xpProgress;
  final double breathOffset;
  final double animValue;
  final bool isBlinking;
  final bool isFeeding;
  final bool isEvolving;
  final double mood;

  /// Worn accessory id (onboarding customization). Null renders exactly
  /// as before this feature existed.
  final String? accessoryId;

  /// Accessory tint as ARGB int. Null uses each accessory's natural color.
  final int? accentColorValue;

  PetPainter({
    required this.species,
    required this.stage,
    required this.xpProgress,
    required this.breathOffset,
    required this.animValue,
    required this.isBlinking,
    required this.isFeeding,
    required this.isEvolving,
    this.mood = 1.0,
    this.accessoryId,
    this.accentColorValue,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(
      size.width / 2,
      (size.height / 2) +
          (stage == PetStage.egg ? breathOffset * 0.5 : breathOffset),
    );
    final unit = size.width / 20;

    // Shadow on ground for all stages
    final shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.3)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width / 2, size.height - (unit * 1.6)),
        width:
            unit *
            (stage == PetStage.egg
                ? 7.5
                : (stage == PetStage.baby ? 7.0 : 10.0)),
        height: unit * 2.2,
      ),
      shadowPaint,
    );

    switch (stage) {
      case PetStage.egg:
        _paintEgg(canvas, size, center, unit);
        break;
      case PetStage.hatchling:
        _paintHatchling(canvas, size, center, unit);
        break;
      case PetStage.baby:
        _paintBaby(canvas, size, center, unit);
        break;
      case PetStage.adult:
        _paintCreature(canvas, size, center, unit, scale: 1.0, isAdult: true);
        break;
      case PetStage.ascended:
        _paintAscended(canvas, size, center, unit);
        break;
    }

    if (accessoryId != null) {
      _paintAccessory(canvas, center, unit);
    }

    if (isEvolving) {
      _paintEvolutionAura(canvas, size, center, unit);
    }
  }

  // ── Realistic Anatomical Shaders & Organic Contour Helpers ──────────────

  Paint _volumetricPaint(
    Rect bounds,
    Color baseColor, {
    Color? highlightColor,
    Color? shadowColor,
    Alignment focalPoint = const Alignment(-0.35, -0.40),
  }) {
    final lit = highlightColor ?? Color.lerp(baseColor, const Color(0xFFFFFBF4), 0.36)!;
    final shadow =
        shadowColor ?? Color.lerp(baseColor, const Color(0xFF1E2B22), 0.24)!;
    return Paint()
      ..shader = RadialGradient(
        center: focalPoint,
        radius: 0.95,
        colors: [lit, baseColor, shadow],
        stops: const [0.0, 0.52, 1.0],
      ).createShader(bounds);
  }

  void _paintCrack(
    Canvas canvas,
    Offset eggCenter,
    double unit,
    Color crackColor,
    Color glowColor,
  ) {
    if (xpProgress > 0.05 || isFeeding) {
      final crackPaint = Paint()
        ..color = crackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round;

      final crackGlowPaint = Paint()
        ..color = glowColor.withValues(alpha: 0.6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5.0
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);

      final crackPath = Path()
        ..moveTo(eggCenter.dx, eggCenter.dy - (unit * 1.0))
        ..lineTo(eggCenter.dx + (unit * 1.2), eggCenter.dy - (unit * 0.2))
        ..lineTo(eggCenter.dx + (unit * 0.6), eggCenter.dy + (unit * 1.2))
        ..lineTo(eggCenter.dx + (unit * 2.0), eggCenter.dy + (unit * 2.0));

      canvas.drawPath(crackPath, crackGlowPaint);
      canvas.drawPath(crackPath, crackPaint);

      if (xpProgress > 0.45 || isFeeding) {
        final crack2 = Path()
          ..moveTo(eggCenter.dx - (unit * 0.5), eggCenter.dy - (unit * 2.2))
          ..lineTo(eggCenter.dx - (unit * 1.6), eggCenter.dy - (unit * 1.2))
          ..lineTo(eggCenter.dx - (unit * 1.1), eggCenter.dy);
        canvas.drawPath(crack2, crackGlowPaint);
        canvas.drawPath(crack2, crackPaint);
      }
    }
  }

  void _paintEgg(Canvas canvas, Size size, Offset center, double unit) {
    switch (species.eggType) {
      case EggType.organic:
        _paintOrganicEgg(canvas, size, center, unit);
        break;
      case EggType.crystalline:
        _paintOrganicEgg(canvas, size, center, unit);
        break;
      case EggType.arcane:
        _paintArcaneEgg(canvas, size, center, unit);
        break;
      case EggType.synthetic:
        _paintSyntheticEgg(canvas, size, center, unit);
        break;
    }
  }

  void _paintOrganicEgg(Canvas canvas, Size size, Offset center, double unit) {
    final eggCenter = Offset(center.dx, center.dy + (unit * 0.5));

    // Cozy dimensional woven crescent nest cradling the egg base
    final nestY = eggCenter.dy + (unit * 4.05);
    final cupPath = Path()
      ..moveTo(eggCenter.dx - unit * 5.8, nestY - unit * 0.65)
      ..cubicTo(
        eggCenter.dx - unit * 5.4,
        nestY + unit * 2.1,
        eggCenter.dx + unit * 5.4,
        nestY + unit * 2.1,
        eggCenter.dx + unit * 5.8,
        nestY - unit * 0.65,
      )
      ..quadraticBezierTo(eggCenter.dx, nestY + unit * 0.45, eggCenter.dx - unit * 5.8, nestY - unit * 0.65)
      ..close();

    canvas.drawPath(
      cupPath,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF9C7248), Color(0xFF6B4726)],
        ).createShader(Rect.fromCenter(center: Offset(eggCenter.dx, nestY + unit * 0.6), width: unit * 11.6, height: unit * 3.0)),
    );
    // Subtle woven twig highlight arcs
    final weavePaint = Paint()
      ..color = const Color(0xFFC49A6C).withValues(alpha: 0.48)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCenter(center: Offset(eggCenter.dx, nestY + unit * 0.25), width: unit * 9.2, height: unit * 1.6),
      0.25,
      2.64,
      false,
      weavePaint,
    );
    // Soft sage-moss leaf accents tucked along the nest sides
    final mossPaint = Paint()..color = const Color(0xFF5D926C).withValues(alpha: 0.88);
    for (final dir in [-1.0, 1.0]) {
      canvas.save();
      canvas.translate(eggCenter.dx + dir * unit * 4.5, nestY - unit * 0.15);
      canvas.rotate(dir * 0.45);
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: unit * 1.8, height: unit * 0.85),
        mossPaint,
      );
      canvas.restore();
    }

    canvas.save();
    final wobbleAmp = isFeeding ? 0.14 : (0.045 + (xpProgress.clamp(0.0, 1.0) * 0.065));
    final rockAngle = math.sin(animValue * 2 * math.pi) * wobbleAmp;
    canvas.translate(eggCenter.dx, eggCenter.dy + (unit * 4));
    canvas.rotate(rockAngle);
    canvas.translate(-eggCenter.dx, -(eggCenter.dy + (unit * 4)));

    final eggBounds = Rect.fromCenter(
      center: Offset(eggCenter.dx, eggCenter.dy - unit * 1.0),
      width: unit * 10.4,
      height: unit * 11.2,
    );
    final eggShellColor = Color.lerp(const Color(0xFFFAF6EF), species.baseColor, 0.38)!;
    final volumetricEggPaint = _volumetricPaint(
      eggBounds,
      eggShellColor,
      highlightColor: const Color(0xFFFFFDF9),
      shadowColor: Color.lerp(species.baseColor, const Color(0xFF1C1917), 0.35),
    );

    final eggPath = Path()
      ..moveTo(eggCenter.dx, eggCenter.dy - (unit * 6.5))
      ..cubicTo(
        eggCenter.dx + (unit * 5.2),
        eggCenter.dy - (unit * 6.0),
        eggCenter.dx + (unit * 5.0),
        eggCenter.dy + (unit * 4.5),
        eggCenter.dx,
        eggCenter.dy + (unit * 4.5),
      )
      ..cubicTo(
        eggCenter.dx - (unit * 5.0),
        eggCenter.dy + (unit * 4.5),
        eggCenter.dx - (unit * 5.2),
        eggCenter.dy - (unit * 6.0),
        eggCenter.dx,
        eggCenter.dy - (unit * 6.5),
      )
      ..close();
    canvas.drawPath(eggPath, volumetricEggPaint);

    // Decorative shell stripes/spots strictly clipped inside egg Path
    canvas.save();
    canvas.clipPath(eggPath);

    final bandPaint = Paint()
      ..color = species.secondaryColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4;
    for (int i = -1; i <= 1; i++) {
      final y = eggCenter.dy + i * unit * 1.5;
      final path = Path()
        ..moveTo(eggCenter.dx - unit * 4.0, y - unit * 0.5)
        ..quadraticBezierTo(
          eggCenter.dx,
          y + unit * 1.0,
          eggCenter.dx + unit * 4.0,
          y - unit * 0.5,
        );
      canvas.drawPath(path, bandPaint);
    }

    _paintSpeciesMarkings(canvas, size, center, unit, PetStage.egg);
    canvas.restore();

    final shellHighlight = Paint()
      ..color = Colors.white.withValues(alpha: 0.35)
      ..style = PaintingStyle.fill;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(
          eggCenter.dx - (unit * 2.2),
          eggCenter.dy - (unit * 2.8),
        ),
        width: unit * 1.8,
        height: unit * 3.2,
      ),
      shellHighlight,
    );

    _paintCrack(
      canvas,
      eggCenter,
      unit,
      const Color(0xFFFEF08A),
      const Color(0xFFF59E0B),
    );
    canvas.restore();
  }

  void _paintArcaneEgg(Canvas canvas, Size size, Offset center, double unit) {
    final eggCenter = Offset(
      center.dx,
      center.dy + (unit * 0.5) - (unit * 0.8),
    );
    final eggPaint = Paint()
      ..color = species.baseColor
      ..style = PaintingStyle.fill;

    final wispPaint = Paint()
      ..color = species.secondaryColor.withValues(alpha: 0.6);
    final nestY = size.height - (unit * 2.0);
    for (int i = 0; i < 5; i++) {
      final wX = center.dx + (i - 2) * unit * 1.5;
      final wY = nestY + math.sin(animValue * 4 * math.pi + i) * unit * 0.5;
      canvas.drawCircle(Offset(wX, wY), unit * 0.4, wispPaint);
    }

    canvas.save();
    final rockAngle =
        math.sin(animValue * 2 * math.pi) * (isFeeding ? 0.12 : 0.05);
    canvas.translate(eggCenter.dx, eggCenter.dy + (unit * 4));
    canvas.rotate(rockAngle);
    canvas.translate(-eggCenter.dx, -(eggCenter.dy + (unit * 4)));

    final eggPath = Path()
      ..moveTo(eggCenter.dx, eggCenter.dy - (unit * 7.5))
      ..cubicTo(
        eggCenter.dx + (unit * 4.0),
        eggCenter.dy - (unit * 5.0),
        eggCenter.dx + (unit * 4.5),
        eggCenter.dy + (unit * 4.5),
        eggCenter.dx,
        eggCenter.dy + (unit * 4.5),
      )
      ..cubicTo(
        eggCenter.dx - (unit * 4.5),
        eggCenter.dy + (unit * 4.5),
        eggCenter.dx - (unit * 4.0),
        eggCenter.dy - (unit * 5.0),
        eggCenter.dx,
        eggCenter.dy - (unit * 7.5),
      )
      ..close();
    canvas.drawPath(eggPath, eggPaint);

    final runePaint = Paint()
      ..color = species.secondaryColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    canvas.drawArc(
      Rect.fromCenter(center: eggCenter, width: unit * 6.0, height: unit * 6.0),
      0.5,
      2.0,
      false,
      runePaint,
    );
    canvas.drawArc(
      Rect.fromCenter(center: eggCenter, width: unit * 6.0, height: unit * 6.0),
      3.5,
      2.0,
      false,
      runePaint,
    );

    canvas.drawArc(
      Rect.fromCenter(center: eggCenter, width: unit * 4.0, height: unit * 4.0),
      1.0,
      1.5,
      false,
      runePaint,
    );
    canvas.drawArc(
      Rect.fromCenter(center: eggCenter, width: unit * 4.0, height: unit * 4.0),
      4.0,
      1.5,
      false,
      runePaint,
    );

    _paintSpeciesMarkings(canvas, size, center, unit, PetStage.egg);

    final hPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawLine(
      Offset(eggCenter.dx - unit, eggCenter.dy),
      Offset(eggCenter.dx + unit, eggCenter.dy),
      hPaint,
    );
    canvas.drawLine(
      Offset(eggCenter.dx, eggCenter.dy - unit),
      Offset(eggCenter.dx, eggCenter.dy + unit),
      hPaint,
    );

    _paintCrack(canvas, eggCenter, unit, Colors.white, species.secondaryColor);
    canvas.restore();
  }

  void _paintSyntheticEgg(
    Canvas canvas,
    Size size,
    Offset center,
    double unit,
  ) {
    final eggCenter = Offset(center.dx, center.dy + (unit * 0.5));
    final eggPaint = Paint()
      ..color = species.baseColor
      ..style = PaintingStyle.fill;

    canvas.save();
    final rockAngle =
        math.sin(animValue * 2 * math.pi) * (isFeeding ? 0.12 : 0.05);
    canvas.translate(eggCenter.dx, eggCenter.dy + (unit * 4));
    canvas.rotate(rockAngle);
    canvas.translate(-eggCenter.dx, -(eggCenter.dy + (unit * 4)));

    final rect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: eggCenter,
        width: unit * 8.0,
        height: unit * 11.0,
      ),
      Radius.circular(unit * 1.5),
    );
    canvas.drawRRect(rect, eggPaint);

    final linePaint = Paint()
      ..color = species.secondaryColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    canvas.drawLine(
      Offset(eggCenter.dx - unit * 4.0, eggCenter.dy - unit * 1.0),
      Offset(eggCenter.dx + unit * 4.0, eggCenter.dy - unit * 1.0),
      linePaint,
    );
    canvas.drawLine(
      Offset(eggCenter.dx - unit * 4.0, eggCenter.dy + unit * 1.0),
      Offset(eggCenter.dx + unit * 4.0, eggCenter.dy + unit * 1.0),
      linePaint,
    );

    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(eggCenter.dx - unit * 3.0, eggCenter.dy),
        width: unit * 0.8,
        height: unit * 1.5,
      ),
      linePaint,
    );
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(eggCenter.dx + unit * 3.0, eggCenter.dy),
        width: unit * 0.8,
        height: unit * 1.5,
      ),
      linePaint,
    );

    final seamPaint = Paint()
      ..color = species.secondaryColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..maskFilter = const MaskFilter.blur(BlurStyle.solid, 3);
    canvas.drawLine(
      Offset(eggCenter.dx - unit * 2.0, eggCenter.dy - unit * 5.0),
      Offset(eggCenter.dx + unit * 2.0, eggCenter.dy - unit * 5.0),
      seamPaint,
    );
    canvas.drawLine(
      Offset(eggCenter.dx - unit * 2.0, eggCenter.dy + unit * 5.0),
      Offset(eggCenter.dx + unit * 2.0, eggCenter.dy + unit * 5.0),
      seamPaint,
    );

    _paintSpeciesMarkings(canvas, size, center, unit, PetStage.egg);

    final scanPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.3)
      ..style = PaintingStyle.fill;
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(eggCenter.dx, eggCenter.dy - unit * 3.0),
        width: unit * 8.0,
        height: unit * 0.8,
      ),
      scanPaint,
    );

    _paintCrack(canvas, eggCenter, unit, Colors.white, species.secondaryColor);
    canvas.restore();
  }

  void _paintSpeciesMarkings(
    Canvas canvas,
    Size size,
    Offset center,
    double unit,
    PetStage stage,
  ) {
    double s = 1.0;
    Offset bodyCenter = center;
    Offset headCenter = center;
    Offset tailCenter = center;

    if (stage == PetStage.egg) {
      s = 0.4;
      bodyCenter = Offset(center.dx, center.dy + unit * 4);
      headCenter = bodyCenter;
      tailCenter = bodyCenter;
    } else if (stage == PetStage.hatchling) {
      s = 0.6;
      final hatchUnit = unit * 0.82;
      final peekBob = math.sin(animValue * 2 * math.pi) * 2.5;
      headCenter = Offset(center.dx, center.dy - (hatchUnit * 1.5) + peekBob);
      bodyCenter = Offset(center.dx, center.dy + hatchUnit * 3.5);
      tailCenter = bodyCenter;
    } else if (stage == PetStage.baby) {
      s = 0.8;
      final babyUnit = unit * 0.78;
      bodyCenter = Offset(center.dx, center.dy + babyUnit * 2.4);
      headCenter = Offset(center.dx, center.dy - babyUnit * 1.2);
      tailCenter = Offset(
        center.dx - (babyUnit * 4.2),
        center.dy + (babyUnit * 2.5),
      );
    } else {
      s = 1.0;
      bodyCenter = Offset(center.dx, center.dy + unit * 1.8);
      headCenter = Offset(center.dx, center.dy - unit * 1.5);
      tailCenter = Offset(center.dx - (unit * 4.6), center.dy + (unit * 1.5));
    }

    final secondaryPaint = Paint()..color = species.secondaryColor;

    switch (species) {
      case PetSpecies.redPanda:
        if (stage != PetStage.egg) {
          for (int dir in [-1, 1]) {
            for (int i = 0; i < 2; i++) {
              final xOffset = dir * unit * s * (1.5 + i * 0.8);
              final yOffset = unit * s * 0.5;
              final path = Path()
                ..moveTo(headCenter.dx + xOffset, headCenter.dy + yOffset)
                ..lineTo(
                  headCenter.dx + xOffset - (dir * unit * s * 0.4),
                  headCenter.dy + yOffset + unit * s * 0.6,
                )
                ..lineTo(
                  headCenter.dx + xOffset + (dir * unit * s * 0.4),
                  headCenter.dy + yOffset + unit * s * 0.6,
                )
                ..close();
              canvas.drawPath(path, secondaryPaint);
            }
          }
        }
        break;
      case PetSpecies.forestFox:
        if (stage != PetStage.egg && stage != PetStage.hatchling) {
          final tuftPaint = Paint()
            ..color = species.baseColor.withValues(alpha: 0.5);
          canvas.drawCircle(
            Offset(tailCenter.dx - unit * s, tailCenter.dy - unit * s),
            unit * s * 1.5,
            tuftPaint,
          );
        }
        if (stage != PetStage.egg) {
          final leafPaint = Paint()
            ..color = species.secondaryColor.withValues(alpha: 0.7);
          final path = Path()
            ..moveTo(bodyCenter.dx, bodyCenter.dy - unit * s)
            ..quadraticBezierTo(
              bodyCenter.dx + unit * s,
              bodyCenter.dy,
              bodyCenter.dx,
              bodyCenter.dy + unit * s,
            )
            ..quadraticBezierTo(
              bodyCenter.dx - unit * s,
              bodyCenter.dy,
              bodyCenter.dx,
              bodyCenter.dy - unit * s,
            )
            ..close();
          canvas.drawPath(path, leafPaint);
        }
        break;
      case PetSpecies.snowLeopard:
        if (stage == PetStage.egg) break;
        final spotPaint = Paint()
          ..color = species.secondaryColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = unit * s * 0.3;
        final spotFill = Paint()
          ..color = species.secondaryColor.withValues(alpha: 0.5);
        final offsets = [
          Offset(bodyCenter.dx - unit * s * 2, bodyCenter.dy - unit * s),
          Offset(bodyCenter.dx + unit * s * 2, bodyCenter.dy - unit * s * 0.5),
          Offset(
            bodyCenter.dx - unit * s * 1.5,
            bodyCenter.dy + unit * s * 1.5,
          ),
          Offset(bodyCenter.dx + unit * s * 1.5, bodyCenter.dy + unit * s * 2),
        ];
        for (var o in offsets) {
          canvas.drawCircle(o, unit * s * 0.6, spotFill);
          canvas.drawCircle(o, unit * s * 0.6, spotPaint);
        }
        break;
      case PetSpecies.stormEagle:
        for (int dir in [-1, 1]) {
          final path = Path()
            ..moveTo(
              bodyCenter.dx + dir * unit * s * 2.5,
              bodyCenter.dy - unit * s * 1.5,
            )
            ..lineTo(
              bodyCenter.dx + dir * unit * s * 3.5,
              bodyCenter.dy - unit * s * 0.5,
            )
            ..lineTo(bodyCenter.dx + dir * unit * s * 2.5, bodyCenter.dy)
            ..lineTo(
              bodyCenter.dx + dir * unit * s * 3.5,
              bodyCenter.dy + unit * s * 1.5,
            );
          final boltPaint = Paint()
            ..color = species.secondaryColor
            ..style = PaintingStyle.stroke
            ..strokeWidth = unit * s * 0.4
            ..strokeJoin = StrokeJoin.miter;
          canvas.drawPath(path, boltPaint);
        }
        break;
      case PetSpecies.crystalGolem:
        final path = Path()
          ..moveTo(bodyCenter.dx, bodyCenter.dy - unit * s * 1.5)
          ..lineTo(bodyCenter.dx + unit * s * 1.5, bodyCenter.dy)
          ..lineTo(bodyCenter.dx, bodyCenter.dy + unit * s * 1.5)
          ..lineTo(bodyCenter.dx - unit * s * 1.5, bodyCenter.dy)
          ..close();
        final diamondPaint = Paint()
          ..color = species.secondaryColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = unit * s * 0.4;
        canvas.drawPath(path, diamondPaint);
        break;
      case PetSpecies.emberWolf:
        if (stage != PetStage.egg) {
          final path = Path();
          path.moveTo(
            bodyCenter.dx - unit * s * 3,
            bodyCenter.dy - unit * s * 2,
          );
          path.quadraticBezierTo(
            bodyCenter.dx - unit * s * 2,
            bodyCenter.dy - unit * s * 4,
            bodyCenter.dx,
            bodyCenter.dy - unit * s * 1.5,
          );
          path.quadraticBezierTo(
            bodyCenter.dx + unit * s * 2,
            bodyCenter.dy - unit * s * 4,
            bodyCenter.dx + unit * s * 3,
            bodyCenter.dy - unit * s * 2,
          );
          path.quadraticBezierTo(
            bodyCenter.dx,
            bodyCenter.dy + unit * s * 1,
            bodyCenter.dx - unit * s * 3,
            bodyCenter.dy - unit * s * 2,
          );
          final flamePaint = Paint()..color = species.secondaryColor;
          canvas.drawPath(path, flamePaint);
        }
        break;
      case PetSpecies.phantomCat:
        final dashPaint = Paint()
          ..color = species.secondaryColor.withValues(alpha: 0.4)
          ..style = PaintingStyle.stroke
          ..strokeWidth = unit * s * 0.4;
        final rect = Rect.fromCenter(
          center: bodyCenter,
          width: unit * s * 11,
          height: unit * s * 10,
        );
        for (double i = 0; i < math.pi * 2; i += math.pi / 8) {
          final px = bodyCenter.dx + math.cos(i) * rect.width / 2;
          final py = bodyCenter.dy + math.sin(i) * rect.height / 2;
          canvas.drawCircle(
            Offset(px, py),
            unit * s * 0.2,
            dashPaint..style = PaintingStyle.fill,
          );
        }
        break;
      case PetSpecies.tideSerpent:
        for (int i = -1; i <= 1; i++) {
          final path = Path()
            ..moveTo(
              bodyCenter.dx - unit * s * 1.5,
              bodyCenter.dy + i * unit * s * 1.5 - unit * s * 0.5,
            )
            ..lineTo(
              bodyCenter.dx,
              bodyCenter.dy + i * unit * s * 1.5 + unit * s * 0.5,
            )
            ..lineTo(
              bodyCenter.dx + unit * s * 1.5,
              bodyCenter.dy + i * unit * s * 1.5 - unit * s * 0.5,
            );
          final chevronPaint = Paint()
            ..color = species.secondaryColor
            ..style = PaintingStyle.stroke
            ..strokeWidth = unit * s * 0.4
            ..strokeCap = StrokeCap.round;
          canvas.drawPath(path, chevronPaint);
        }
        break;
      case PetSpecies.ironBear:
        final barPaint = Paint()
          ..color = species.secondaryColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = unit * s * 0.5
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(
          Offset(
            bodyCenter.dx - unit * s * 2.5,
            bodyCenter.dy - unit * s * 0.8,
          ),
          Offset(
            bodyCenter.dx + unit * s * 2.5,
            bodyCenter.dy - unit * s * 0.8,
          ),
          barPaint,
        );
        canvas.drawLine(
          Offset(
            bodyCenter.dx - unit * s * 2.5,
            bodyCenter.dy + unit * s * 0.8,
          ),
          Offset(
            bodyCenter.dx + unit * s * 2.5,
            bodyCenter.dy + unit * s * 0.8,
          ),
          barPaint,
        );
        break;
      case PetSpecies.voidDrake:
        if (stage != PetStage.egg) {
          final hornPath = Path()
            ..moveTo(
              headCenter.dx - unit * s * 0.8,
              headCenter.dy - unit * s * 3.5,
            )
            ..lineTo(headCenter.dx, headCenter.dy - unit * s * 5.0)
            ..lineTo(
              headCenter.dx + unit * s * 0.8,
              headCenter.dy - unit * s * 3.5,
            )
            ..close();
          canvas.drawPath(hornPath, secondaryPaint);
        }
        final crackPath = Path()
          ..moveTo(bodyCenter.dx - unit * s * 1.5, bodyCenter.dy - unit * s * 2)
          ..lineTo(
            bodyCenter.dx - unit * s * 0.5,
            bodyCenter.dy - unit * s * 0.5,
          )
          ..lineTo(
            bodyCenter.dx - unit * s * 2.0,
            bodyCenter.dy + unit * s * 0.5,
          )
          ..lineTo(
            bodyCenter.dx - unit * s * 1.0,
            bodyCenter.dy + unit * s * 2.5,
          );
        final crackPaint = Paint()
          ..color = species.secondaryColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = unit * s * 0.4
          ..strokeJoin = StrokeJoin.miter;
        canvas.drawPath(crackPath, crackPaint);
        break;
      case PetSpecies.cyberLynx:
        final circuitPaint = Paint()
          ..color = species.secondaryColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = unit * s * 0.4
          ..strokeCap = StrokeCap.square;
        canvas.drawLine(
          Offset(bodyCenter.dx - unit * s * 3, bodyCenter.dy),
          Offset(bodyCenter.dx + unit * s * 3, bodyCenter.dy),
          circuitPaint,
        );
        canvas.drawLine(
          Offset(bodyCenter.dx - unit * s * 1.5, bodyCenter.dy),
          Offset(bodyCenter.dx - unit * s * 1.5, bodyCenter.dy - unit * s * 2),
          circuitPaint,
        );
        canvas.drawLine(
          Offset(bodyCenter.dx + unit * s * 1.5, bodyCenter.dy),
          Offset(bodyCenter.dx + unit * s * 1.5, bodyCenter.dy + unit * s * 2),
          circuitPaint,
        );
        canvas.drawCircle(
          Offset(bodyCenter.dx - unit * s * 3, bodyCenter.dy),
          unit * s * 0.6,
          secondaryPaint,
        );
        canvas.drawCircle(
          Offset(bodyCenter.dx + unit * s * 3, bodyCenter.dy),
          unit * s * 0.6,
          secondaryPaint,
        );
        canvas.drawCircle(
          Offset(bodyCenter.dx - unit * s * 1.5, bodyCenter.dy - unit * s * 2),
          unit * s * 0.6,
          secondaryPaint,
        );
        canvas.drawCircle(
          Offset(bodyCenter.dx + unit * s * 1.5, bodyCenter.dy + unit * s * 2),
          unit * s * 0.6,
          secondaryPaint,
        );
        break;
    }
  }

  // ── Redesigned Calm Chibi Companion Stages (Hatchling, Young, Adult, Ascended) ──

  void _paintHatchling(Canvas canvas, Size size, Offset center, double unit) {
    final sway = math.sin(animValue * 2 * math.pi) * unit * 0.16;
    final headCenter = Offset(center.dx, center.dy - unit * 1.1 + sway * 0.5);
    final headR = unit * 3.85;

    _drawChibiHead(
      canvas,
      headCenter,
      headR,
      scale: 0.88,
      isHatchling: true,
    );

    final cupTopY = center.dy + unit * 0.65;
    final cupBotY = center.dy + unit * 4.75;
    final cupW = unit * 4.55;
    final shellRect = Rect.fromLTRB(
      center.dx - cupW,
      cupTopY,
      center.dx + cupW,
      cupBotY,
    );
    final shellColor = Color.lerp(const Color(0xFFFAF6EE), species.baseColor, 0.22)!;
    final shellPath = Path()
      ..moveTo(center.dx - cupW, cupTopY + unit * 0.35)
      ..lineTo(center.dx - cupW * 0.62, cupTopY - unit * 0.35)
      ..lineTo(center.dx - cupW * 0.28, cupTopY + unit * 0.42)
      ..lineTo(center.dx, cupTopY - unit * 0.42)
      ..lineTo(center.dx + cupW * 0.30, cupTopY + unit * 0.40)
      ..lineTo(center.dx + cupW * 0.65, cupTopY - unit * 0.32)
      ..lineTo(center.dx + cupW, cupTopY + unit * 0.35)
      ..cubicTo(
        center.dx + cupW * 1.02,
        cupBotY - unit * 0.2,
        center.dx + cupW * 0.55,
        cupBotY + unit * 0.4,
        center.dx,
        cupBotY + unit * 0.4,
      )
      ..cubicTo(
        center.dx - cupW * 0.55,
        cupBotY + unit * 0.4,
        center.dx - cupW * 1.02,
        cupBotY - unit * 0.2,
        center.dx - cupW,
        cupTopY + unit * 0.35,
      )
      ..close();

    canvas.drawPath(
      shellPath,
      _volumetricPaint(
        shellRect,
        shellColor,
        highlightColor: const Color(0xFFFFFDF9),
        shadowColor: Color.lerp(shellColor, const Color(0xFF1E2B22), 0.22),
      ),
    );
    canvas.drawPath(
      shellPath,
      Paint()
        ..color = const Color(0xFF1E2B22).withValues(alpha: 0.14)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );

    canvas.save();
    canvas.clipPath(shellPath);
    canvas.drawPath(
      Path()
        ..moveTo(center.dx - cupW, cupTopY + unit * 2.0)
        ..quadraticBezierTo(center.dx, cupTopY + unit * 2.9, center.dx + cupW, cupTopY + unit * 2.0),
      Paint()
        ..color = species.secondaryColor.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4,
    );
    canvas.restore();

    final pawPaint = Paint()..color = species.baseColor;
    final pawStroke = Paint()
      ..color = const Color(0xFF1E2B22).withValues(alpha: 0.16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;
    for (final dir in [-1.0, 1.0]) {
      final pawRect = Rect.fromCenter(
        center: Offset(center.dx + dir * unit * 2.35, cupTopY + unit * 0.35),
        width: unit * 1.65,
        height: unit * 1.15,
      );
      canvas.drawOval(pawRect, pawPaint);
      canvas.drawOval(pawRect, pawStroke);
    }
  }

  void _paintBaby(Canvas canvas, Size size, Offset center, double unit) {
    _paintChibiCompanion(
      canvas,
      size,
      center,
      unit,
      scale: 0.78,
      isAdult: false,
      isAscended: false,
    );
  }

  void _paintCreature(
    Canvas canvas,
    Size size,
    Offset center,
    double unit, {
    required double scale,
    required bool isAdult,
  }) {
    _paintChibiCompanion(
      canvas,
      size,
      center,
      unit,
      scale: scale,
      isAdult: isAdult,
      isAscended: false,
    );
  }

  void _paintAscended(Canvas canvas, Size size, Offset center, double unit) {
    _paintChibiCompanion(
      canvas,
      size,
      center,
      unit,
      scale: 1.04,
      isAdult: true,
      isAscended: true,
    );
  }

  void _paintChibiCompanion(
    Canvas canvas,
    Size size,
    Offset center,
    double unit, {
    required double scale,
    required bool isAdult,
    required bool isAscended,
  }) {
    final s = scale;
    final u = unit * s;
    final bob = math.sin(animValue * 2 * math.pi) * u * 0.14;
    // Stage 3 (Young): chubby sitting big-headed proportions; Stage 4 (Adult): taller guardian proportions
    final bodyCenter = Offset(center.dx, center.dy + u * (isAdult ? 1.85 : 2.15) + bob * 0.5);
    final headCenter = Offset(center.dx, center.dy - u * (isAdult ? 2.20 : 1.55) + bob);
    final headR = u * (isAdult ? 3.55 : 4.25);

    if (isAscended) {
      final haloCenter = Offset(headCenter.dx, headCenter.dy - headR * 1.18);
      canvas.drawOval(
        Rect.fromCenter(center: haloCenter, width: u * 4.4, height: u * 1.25),
        Paint()
          ..color = const Color(0xFFFDE047).withValues(alpha: 0.85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = u * 0.34,
      );
      final sparklePaint = Paint()..color = const Color(0xFFFEF08A);
      for (int i = 0; i < 4; i++) {
        final angle = animValue * 2 * math.pi + i * (math.pi / 2);
        final sx = center.dx + math.cos(angle) * u * 5.6;
        final sy = center.dy - u * 0.4 + math.sin(angle) * u * 3.2;
        canvas.drawCircle(Offset(sx, sy), u * 0.24, sparklePaint);
      }
    }

    _drawChibiTail(canvas, bodyCenter, u, isAdult: isAdult);

    final footColor = Color.lerp(species.baseColor, const Color(0xFF1E2B22), 0.16)!;
    for (final dir in [-1.0, 1.0]) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(bodyCenter.dx + dir * u * 1.75, bodyCenter.dy + u * 2.65),
          width: u * 1.95,
          height: u * 1.15,
        ),
        Paint()..color = footColor,
      );
    }

    final bodyW = u * (isAdult ? 6.4 : 5.2);
    final bodyH = u * (isAdult ? 6.1 : 4.2);
    final bodyRect = Rect.fromCenter(center: bodyCenter, width: bodyW, height: bodyH);
    final bodyPath = Path()
      ..addRRect(RRect.fromRectAndRadius(bodyRect, Radius.circular(u * (isAdult ? 2.65 : 2.1))));

    canvas.drawPath(bodyPath, _volumetricPaint(bodyRect, species.baseColor));
    canvas.drawPath(
      bodyPath,
      Paint()
        ..color = const Color(0xFF1E2B22).withValues(alpha: 0.28)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.7,
    );

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(bodyCenter.dx, bodyCenter.dy + u * 0.35),
        width: bodyW * (isAdult ? 0.62 : 0.56),
        height: bodyH * (isAdult ? 0.72 : 0.62),
      ),
      Paint()..color = const Color(0xFFF7F6F0),
    );

    // Adult-only species body accents to distinguish Stage 4 clearly from Stage 3
    if (isAdult && species == PetSpecies.snowLeopard) {
      final rosette = Paint()..color = species.secondaryColor.withValues(alpha: 0.36);
      canvas.drawCircle(Offset(bodyCenter.dx - bodyW * 0.34, bodyCenter.dy - bodyH * 0.10), u * 0.42, rosette);
      canvas.drawCircle(Offset(bodyCenter.dx + bodyW * 0.34, bodyCenter.dy + bodyH * 0.08), u * 0.38, rosette);
    }

    if (isAdult) {
      final scarfY = bodyCenter.dy - bodyH * 0.36;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(bodyCenter.dx, scarfY), width: bodyW * 0.68, height: u * 0.95),
          Radius.circular(u * 0.5),
        ),
        Paint()..color = const Color(0xFF4A7C59),
      );
      canvas.drawCircle(
        Offset(bodyCenter.dx, scarfY + u * 0.35),
        u * 0.36,
        Paint()..color = const Color(0xFFE5BA5C),
      );
    }

    final armAngle = math.sin(animValue * 2 * math.pi) * 0.08;
    for (final dir in [-1.0, 1.0]) {
      canvas.save();
      canvas.translate(bodyCenter.dx + dir * bodyW * 0.42, bodyCenter.dy - u * (isAdult ? 0.35 : 0.15));
      canvas.rotate(dir * ((isAdult ? 0.25 : 0.85) + armAngle));
      final armRect = Rect.fromCenter(
        center: Offset(0, u * 0.75),
        width: u * 1.45,
        height: u * 2.05,
      );
      canvas.drawOval(armRect, _volumetricPaint(armRect, species.baseColor));
      canvas.restore();
    }

    _drawChibiHead(
      canvas,
      headCenter,
      headR,
      scale: s,
      isHatchling: false,
    );
  }

  void _drawChibiTail(
    Canvas canvas,
    Offset bodyCenter,
    double u, {
    required bool isAdult,
  }) {
    final wag = math.sin(animValue * 2 * math.pi + 0.5) * 0.14;
    canvas.save();
    canvas.translate(bodyCenter.dx + u * 2.3, bodyCenter.dy + u * 1.1);
    canvas.rotate(wag);

    switch (species) {
      case PetSpecies.redPanda:
      case PetSpecies.forestFox:
      case PetSpecies.snowLeopard:
      case PetSpecies.emberWolf:
        final tailLen = u * (isAdult ? 4.4 : 3.5);
        final tailPath = Path()
          ..moveTo(0, 0)
          ..cubicTo(tailLen * 0.45, -u * 2.6, tailLen * 1.1, -u * 2.2, tailLen * 0.95, -u * 0.2)
          ..cubicTo(tailLen * 0.85, u * 1.3, u * 1.0, u * 1.2, 0, u * 0.4)
          ..close();
        canvas.drawPath(tailPath, Paint()..color = species.baseColor);
        canvas.save();
        canvas.clipPath(tailPath);
        canvas.drawCircle(
          Offset(tailLen * 0.88, -u * 0.6),
          u * 1.35,
          Paint()
            ..color = species == PetSpecies.redPanda
                ? species.secondaryColor
                : const Color(0xFFF7F6F0),
        );
        canvas.restore();
        break;
      case PetSpecies.ironBear:
      case PetSpecies.crystalGolem:
        canvas.drawCircle(
          Offset(u * 0.65, -u * 0.15),
          u * 0.95,
          Paint()
            ..color = species == PetSpecies.ironBear
                ? Color.lerp(species.baseColor, const Color(0xFF1E2B22), 0.14)!
                : species.secondaryColor,
        );
        break;
      default:
        final sleekTail = Path()
          ..moveTo(0, 0)
          ..quadraticBezierTo(u * 3.0, -u * 2.2, u * 3.6, -u * 0.5)
          ..quadraticBezierTo(u * 2.4, u * 0.9, 0, u * 0.4)
          ..close();
        canvas.drawPath(sleekTail, Paint()..color = species.secondaryColor);
        break;
    }
    canvas.restore();
  }

  void _drawChibiHead(
    Canvas canvas,
    Offset c,
    double r, {
    required double scale,
    required bool isHatchling,
  }) {
    final u = r / 3.85;
    _drawChibiEars(canvas, c, r, u);

    final headRect = Rect.fromCenter(center: c, width: r * 2.18, height: r * 1.90);
    final headPath = Path()
      ..addRRect(RRect.fromRectAndRadius(headRect, Radius.circular(r * 0.88)));

    canvas.drawPath(headPath, _volumetricPaint(headRect, species.baseColor));
    canvas.drawPath(
      headPath,
      Paint()
        ..color = const Color(0xFF1E2B22).withValues(alpha: 0.28)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.7,
    );

    final cream = const Color(0xFFF8F7F2);
    if (species == PetSpecies.redPanda || species == PetSpecies.forestFox) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(c.dx, c.dy + r * 0.28), width: r * 1.72, height: r * 1.05),
        Paint()..color = cream,
      );
      if (species == PetSpecies.redPanda) {
        canvas.drawOval(
          Rect.fromCenter(center: Offset(c.dx - r * 0.44, c.dy - r * 0.34), width: r * 0.32, height: r * 0.20),
          Paint()..color = cream,
        );
        canvas.drawOval(
          Rect.fromCenter(center: Offset(c.dx + r * 0.44, c.dy - r * 0.34), width: r * 0.32, height: r * 0.20),
          Paint()..color = cream,
        );
      }
    } else if (species == PetSpecies.snowLeopard) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(c.dx, c.dy + r * 0.30), width: r * 1.25, height: r * 0.82),
        Paint()..color = cream,
      );
      final spotColor = species.secondaryColor.withValues(alpha: 0.38);
      canvas.drawCircle(Offset(c.dx - r * 0.42, c.dy - r * 0.48), r * 0.12, Paint()..color = spotColor);
      canvas.drawCircle(Offset(c.dx + r * 0.42, c.dy - r * 0.48), r * 0.12, Paint()..color = spotColor);
      canvas.drawCircle(Offset(c.dx, c.dy - r * 0.58), r * 0.10, Paint()..color = spotColor);
    } else {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(c.dx, c.dy + r * 0.26), width: r * 1.15, height: r * 0.78),
        Paint()..color = cream.withValues(alpha: 0.92),
      );
    }

    final cheekPaint = Paint()..color = const Color(0xFFE79C8D).withValues(alpha: 0.50);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(c.dx - r * 0.58, c.dy + r * 0.20), width: r * 0.36, height: r * 0.20),
      cheekPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(c.dx + r * 0.58, c.dy + r * 0.20), width: r * 0.36, height: r * 0.20),
      cheekPaint,
    );

    final ink = const Color(0xFF1E2420);
    final eyeY = c.dy - r * 0.04;
    final eyeXOff = r * 0.42;

    if (isBlinking || isFeeding) {
      final arcPaint = Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.11
        ..strokeCap = StrokeCap.round;
      for (final dir in [-1.0, 1.0]) {
        if (isFeeding) {
          canvas.drawPath(
            Path()
              ..moveTo(c.dx + dir * eyeXOff - r * 0.16, eyeY + r * 0.04)
              ..quadraticBezierTo(c.dx + dir * eyeXOff, eyeY - r * 0.18, c.dx + dir * eyeXOff + r * 0.16, eyeY + r * 0.04),
            arcPaint,
          );
        } else {
          canvas.drawLine(
            Offset(c.dx + dir * eyeXOff - r * 0.15, eyeY),
            Offset(c.dx + dir * eyeXOff + r * 0.15, eyeY),
            arcPaint,
          );
        }
      }
    } else {
      for (final dir in [-1.0, 1.0]) {
        final ex = c.dx + dir * eyeXOff;
        canvas.drawCircle(Offset(ex, eyeY), r * 0.21, Paint()..color = ink);
        canvas.drawCircle(Offset(ex - r * 0.07, eyeY - r * 0.07), r * 0.075, Paint()..color = Colors.white);
        canvas.drawCircle(
          Offset(ex + r * 0.06, eyeY + r * 0.06),
          r * 0.035,
          Paint()..color = Colors.white.withValues(alpha: 0.75),
        );
      }
    }

    final noseY = c.dy + r * 0.16;
    canvas.drawOval(
      Rect.fromCenter(center: Offset(c.dx, noseY), width: r * 0.24, height: r * 0.16),
      Paint()..color = ink,
    );
    canvas.drawPath(
      Path()
        ..moveTo(c.dx - r * 0.18, noseY + r * 0.16)
        ..quadraticBezierTo(c.dx, noseY + r * 0.30, c.dx + r * 0.18, noseY + r * 0.16),
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.065
        ..strokeCap = StrokeCap.round,
    );
  }

  void _drawChibiEars(Canvas canvas, Offset c, double r, double u) {
    final innerEar = const Color(0xFFF4DCD6);
    switch (species) {
      case PetSpecies.forestFox:
      case PetSpecies.cyberLynx:
      case PetSpecies.emberWolf:
      case PetSpecies.phantomCat:
        for (final dir in [-1.0, 1.0]) {
          final ear = Path()
            ..moveTo(c.dx + dir * r * 0.34, c.dy - r * 0.74)
            ..lineTo(c.dx + dir * r * 0.92, c.dy - r * 1.38)
            ..quadraticBezierTo(c.dx + dir * r * 1.05, c.dy - r * 0.55, c.dx + dir * r * 0.85, c.dy - r * 0.28)
            ..close();
          canvas.drawPath(ear, Paint()..color = species.baseColor);
          final inner = Path()
            ..moveTo(c.dx + dir * r * 0.48, c.dy - r * 0.72)
            ..lineTo(c.dx + dir * r * 0.84, c.dy - r * 1.14)
            ..lineTo(c.dx + dir * r * 0.78, c.dy - r * 0.45)
            ..close();
          canvas.drawPath(inner, Paint()..color = innerEar);
        }
        break;
      case PetSpecies.stormEagle:
        canvas.drawOval(
          Rect.fromCenter(center: Offset(c.dx, c.dy - r * 1.02), width: r * 0.65, height: r * 0.42),
          Paint()..color = species.secondaryColor,
        );
        break;
      case PetSpecies.voidDrake:
        for (final dir in [-1.0, 1.0]) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(center: Offset(c.dx + dir * r * 0.55, c.dy - r * 0.98), width: r * 0.30, height: r * 0.52),
              Radius.circular(r * 0.15),
            ),
            Paint()..color = species.secondaryColor,
          );
        }
        break;
      default:
        for (final dir in [-1.0, 1.0]) {
          final ec = Offset(c.dx + dir * r * 0.78, c.dy - r * 0.72);
          canvas.drawCircle(ec, r * 0.38, Paint()..color = species.baseColor);
          canvas.drawCircle(ec, r * 0.21, Paint()..color = innerEar);
        }
        break;
    }
  }

  void _paintEvolutionAura(
    Canvas canvas,
    Size size,
    Offset center,
    double unit,
  ) {
    final sparklePaint = Paint()
      ..color = species.secondaryColor.withValues(alpha: 0.70)
      ..style = PaintingStyle.fill;

    const sparkleCount = 4;
    for (int i = 0; i < sparkleCount; i++) {
      final angle = (i * (2 * math.pi / sparkleCount)) + (animValue * 0.35);
      final radius =
          (unit * 6.0) + (math.sin(animValue * 2 * math.pi + i) * unit * 0.5);
      final spX = center.dx + (math.cos(angle) * radius);
      final spY = center.dy + (math.sin(angle) * radius);

      final markPath = Path()
        ..moveTo(spX, spY - (unit * 0.42))
        ..lineTo(spX + (unit * 0.42), spY)
        ..lineTo(spX, spY + (unit * 0.42))
        ..lineTo(spX - (unit * 0.42), spY)
        ..close();
      canvas.drawPath(markPath, sparklePaint);
    }
  }

  /// Draws the player-chosen accessory over the stage art, using the same
  /// head geometry each stage painter uses. Unknown ids (e.g. adventure
  /// cosmetics with no drawing yet) render nothing.
  void _paintAccessory(Canvas canvas, Offset center, double unit) {
    final id = accessoryId;
    if (id == null) return;
    final accent = accentColorValue != null
        ? Color(accentColorValue!)
        : null;

    if (stage == PetStage.egg) {
      // Resting in the nest beside the egg, so the choice is visible on
      // the dashboard from day one, before hatching.
      final eggCenter = Offset(center.dx, center.dy + unit * 0.5);
      final anchor = Offset(
        eggCenter.dx + unit * 4.35,
        eggCenter.dy + unit * 4.6,
      );
      canvas.save();
      canvas.translate(anchor.dx, anchor.dy);
      canvas.rotate(-0.16);
      canvas.translate(-anchor.dx, -anchor.dy);
      _drawAccessoryShape(canvas, id, anchor, unit * 1.5, accent);
      canvas.restore();
      return;
    }

    final Offset headCenter;
    final double headR;
    if (stage == PetStage.hatchling) {
      final sway = math.sin(animValue * 2 * math.pi) * unit * 0.16;
      headCenter = Offset(center.dx, center.dy - unit * 1.1 + sway * 0.5);
      headR = unit * 3.85;
    } else {
      final s = switch (stage) {
        PetStage.baby => 0.78,
        PetStage.ascended => 1.04,
        _ => 1.0,
      };
      final u2 = unit * s;
      final bob = math.sin(animValue * 2 * math.pi) * u2 * 0.14;
      final isAdult = stage != PetStage.baby;
      headCenter = Offset(
        center.dx,
        center.dy - u2 * (isAdult ? 2.20 : 1.55) + bob,
      );
      headR = u2 * (isAdult ? 3.55 : 4.25);
    }
    _drawAccessoryShape(canvas, id, headCenter, headR, accent);
  }

  void _drawAccessoryShape(
    Canvas canvas,
    String id,
    Offset headCenter,
    double headR,
    Color? accent,
  ) {
    switch (id) {
      case 'moss_hat':
        _drawMossHat(canvas, headCenter, headR, accent);
      case 'starry_scarf':
        _drawStarryScarf(canvas, headCenter, headR, accent);
      case 'flower_crown':
        _drawFlowerCrown(canvas, headCenter, headR, accent);
      case 'feather_badge':
        _drawFeatherBadge(canvas, headCenter, headR, accent);
      default:
        break;
    }
  }

  void _drawMossHat(
    Canvas canvas,
    Offset headCenter,
    double headR,
    Color? accent,
  ) {
    final color = accent ?? const Color(0xFF5D926C);
    final baseY = headCenter.dy - headR * 0.82;
    final w = headR * 1.5;
    final h = headR * 0.95;
    final dome = Path()
      ..moveTo(headCenter.dx - w / 2, baseY)
      ..arcTo(
        Rect.fromCenter(
          center: Offset(headCenter.dx, baseY),
          width: w,
          height: h * 2,
        ),
        math.pi,
        math.pi,
        false,
      )
      ..close();
    canvas.drawPath(dome, Paint()..color = color);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(headCenter.dx, baseY),
          width: w * 1.04,
          height: headR * 0.24,
        ),
        Radius.circular(headR * 0.12),
      ),
      Paint()
        ..color = Color.lerp(color, const Color(0xFF1E2B22), 0.28)!,
    );
    final leafPaint = Paint()
      ..color = Color.lerp(color, const Color(0xFFFFFFFF), 0.25)!;
    for (final dir in [-1.0, 1.0]) {
      canvas.save();
      canvas.translate(
        headCenter.dx + dir * headR * 0.16,
        baseY - h + headR * 0.08,
      );
      canvas.rotate(dir * 0.55);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset.zero,
          width: headR * 0.58,
          height: headR * 0.27,
        ),
        leafPaint,
      );
      canvas.restore();
    }
  }

  void _drawStarryScarf(
    Canvas canvas,
    Offset headCenter,
    double headR,
    Color? accent,
  ) {
    final color = accent ?? const Color(0xFF6366F1);
    final bandCenter = Offset(
      headCenter.dx,
      headCenter.dy + headR * 0.80,
    );
    final w = headR * 1.75;
    final h = headR * 0.44;
    final paint = Paint()..color = color;

    // Hanging tail behind the band's right side.
    canvas.save();
    canvas.translate(bandCenter.dx + w * 0.34, bandCenter.dy);
    canvas.rotate(0.28);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(0, h * 0.85),
          width: headR * 0.52,
          height: h * 1.8,
        ),
        Radius.circular(headR * 0.12),
      ),
      paint,
    );
    canvas.restore();

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: bandCenter, width: w, height: h),
        Radius.circular(h / 2),
      ),
      paint,
    );

    final dotPaint = Paint()
      ..color = const Color(0xFFFFF7D6).withValues(alpha: 0.95);
    for (final (dx, dy) in const [
      (-0.34, 0.0),
      (-0.16, 0.12),
      (0.0, -0.13),
      (0.16, 0.10),
      (0.33, -0.04),
    ]) {
      canvas.drawCircle(
        Offset(bandCenter.dx + dx * w, bandCenter.dy + dy * h),
        headR * 0.075,
        dotPaint,
      );
    }
  }

  void _drawFlowerCrown(
    Canvas canvas,
    Offset headCenter,
    double headR,
    Color? accent,
  ) {
    final petalColor = accent ?? const Color(0xFFF2A7BB);
    canvas.drawArc(
      Rect.fromCenter(
        center: headCenter,
        width: headR * 2.06,
        height: headR * 2.2,
      ),
      math.pi * 1.12,
      math.pi * 0.76,
      false,
      Paint()
        ..color = const Color(0xFF5D926C)
        ..style = PaintingStyle.stroke
        ..strokeWidth = headR * 0.17
        ..strokeCap = StrokeCap.round,
    );

    final petalPaint = Paint()..color = petalColor;
    final centerPaint = Paint()..color = const Color(0xFFF6C453);
    for (var i = 0; i < 5; i++) {
      final angle = math.pi * (1.12 + 0.76 * (i / 4));
      final flowerCenter = Offset(
        headCenter.dx + math.cos(angle) * headR * 1.03,
        headCenter.dy + math.sin(angle) * headR * 1.1,
      );
      for (var p = 0; p < 5; p++) {
        final petalAngle = (p / 5) * math.pi * 2;
        canvas.drawCircle(
          Offset(
            flowerCenter.dx + math.cos(petalAngle) * headR * 0.17,
            flowerCenter.dy + math.sin(petalAngle) * headR * 0.17,
          ),
          headR * 0.16,
          petalPaint,
        );
      }
      canvas.drawCircle(flowerCenter, headR * 0.13, centerPaint);
    }
  }

  void _drawFeatherBadge(
    Canvas canvas,
    Offset headCenter,
    double headR,
    Color? accent,
  ) {
    final color = accent ?? const Color(0xFFE8EEF2);
    final pin = Offset(
      headCenter.dx + headR * 0.66,
      headCenter.dy + headR * 1.02,
    );
    final len = headR * 1.25;
    final wid = headR * 0.52;

    canvas.save();
    canvas.translate(pin.dx, pin.dy);
    canvas.rotate(-0.5);
    final feather = Path()
      ..moveTo(0, -len / 2)
      ..quadraticBezierTo(wid * 0.72, -len * 0.08, 0, len / 2)
      ..quadraticBezierTo(-wid * 0.72, -len * 0.08, 0, -len / 2);
    canvas.drawPath(feather, Paint()..color = color);
    final edgeColor = Color.lerp(color, const Color(0xFF1E2B22), 0.35)!;
    canvas.drawPath(
      feather,
      Paint()
        ..color = edgeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = headR * 0.06,
    );
    canvas.drawLine(
      Offset(0, -len * 0.42),
      Offset(0, len * 0.52),
      Paint()
        ..color = edgeColor
        ..strokeWidth = headR * 0.07
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();

    // Golden pin head the badge hangs from.
    canvas.drawCircle(
      pin,
      headR * 0.13,
      Paint()..color = const Color(0xFFE5BA5C),
    );
  }

  @override
  bool shouldRepaint(covariant PetPainter oldDelegate) {
    return oldDelegate.species != species ||
        oldDelegate.stage != stage ||
        oldDelegate.xpProgress != xpProgress ||
        oldDelegate.breathOffset != breathOffset ||
        oldDelegate.animValue != animValue ||
        oldDelegate.isBlinking != isBlinking ||
        oldDelegate.isFeeding != isFeeding ||
        oldDelegate.isEvolving != isEvolving ||
        oldDelegate.mood != mood ||
        oldDelegate.accessoryId != accessoryId ||
        oldDelegate.accentColorValue != accentColorValue;
  }
}
