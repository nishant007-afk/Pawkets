import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../models/pet.dart';
import '../../core/constants/game_constants.dart';

class PetCanvas extends StatefulWidget {
  final Pet pet;
  final double size;
  final bool isFeeding;
  final bool isEvolving;

  const PetCanvas({
    super.key,
    required this.pet,
    this.size = 200,
    this.isFeeding = false,
    this.isEvolving = false,
  });

  @override
  State<PetCanvas> createState() => _PetCanvasState();
}

class _PetCanvasState extends State<PetCanvas>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final breath = math.sin(_controller.value * 2 * math.pi) * 3.5;
          final blinkProgress = _controller.value;
          final isBlinking = blinkProgress > 0.94;

          return CustomPaint(
            size: Size(widget.size, widget.size),
            painter: _PetPainter(
              species: widget.pet.species,
              stage: widget.pet.petStage,
              xpProgress: widget.pet.progressToNextLevel,
              breathOffset: breath,
              animValue: _controller.value,
              isBlinking: isBlinking,
              isFeeding: widget.isFeeding,
              isEvolving: widget.isEvolving,
            ),
          );
        },
      ),
    );
  }
}

class _PetPainter extends CustomPainter {
  final PetSpecies species;
  final PetStage stage;
  final double xpProgress;
  final double breathOffset;
  final double animValue;
  final bool isBlinking;
  final bool isFeeding;
  final bool isEvolving;

  _PetPainter({
    required this.species,
    required this.stage,
    required this.xpProgress,
    required this.breathOffset,
    required this.animValue,
    required this.isBlinking,
    required this.isFeeding,
    required this.isEvolving,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(
        size.width / 2,
        (size.height / 2) +
            (stage == PetStage.egg ? breathOffset * 0.5 : breathOffset));
    final unit = size.width / 20;

    // Shadow on ground for all stages
    final shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.3)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width / 2, size.height - (unit * 1.6)),
        width: unit *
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

    if (isEvolving) {
      _paintEvolutionAura(canvas, size, center, unit);
    }
  }

  void _paintEye(Canvas canvas, Offset eye, double eyeUnit, Paint darkPaint,
      Paint whitePaint, bool isBlinking, {bool isFierce = false}) {
    if (isBlinking) {
      final blinkPaint = Paint()
        ..color = darkPaint.color
        ..strokeWidth = eyeUnit * 0.7
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        Offset(eye.dx - eyeUnit * 1.1, eye.dy),
        Offset(eye.dx + eyeUnit * 1.1, eye.dy),
        blinkPaint,
      );
    } else {
      // Pokemon/anime-inspired creature eye
      final eyeWidth = eyeUnit * (isFierce ? 2.0 : 2.3);
      final eyeHeight = eyeUnit * (isFierce ? 2.5 : 3.1);

      // Outer Sclera with dark anime contour
      final scleraRect = Rect.fromCenter(center: eye, width: eyeWidth, height: eyeHeight);
      canvas.drawOval(scleraRect, whitePaint);

      final contourPaint = Paint()
        ..color = const Color(0xFF0F172A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = eyeUnit * 0.4;
      canvas.drawOval(scleraRect, contourPaint);

      // Stylized Iris matching species accent
      final irisWidth = eyeWidth * 0.75;
      final irisHeight = eyeHeight * 0.82;
      final irisRect = Rect.fromCenter(center: eye, width: irisWidth, height: irisHeight);
      final irisPaint = Paint()..color = species.secondaryColor;
      canvas.drawOval(irisRect, irisPaint);

      // Deep dark pupil
      final pupilRect = Rect.fromCenter(
        center: Offset(eye.dx, eye.dy + eyeUnit * 0.1),
        width: irisWidth * 0.45,
        height: irisHeight * 0.65,
      );
      canvas.drawOval(pupilRect, darkPaint);

      // Double anime specular shines (upper-left main gleam + lower-right twinkle)
      final shinePaint = Paint()..color = Colors.white;
      canvas.drawCircle(
        Offset(eye.dx - eyeUnit * 0.35, eye.dy - eyeUnit * 0.6),
        eyeUnit * 0.42,
        shinePaint,
      );
      canvas.drawCircle(
        Offset(eye.dx + eyeUnit * 0.3, eye.dy + eyeUnit * 0.5),
        eyeUnit * 0.22,
        shinePaint,
      );
    }
  }

  void _paintCrack(Canvas canvas, Offset eggCenter, double unit,
      Color crackColor, Color glowColor) {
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
        _paintCrystallineEgg(canvas, size, center, unit);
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
    final eggPaint = Paint()
      ..color = species.baseColor
      ..style = PaintingStyle.fill;

    final nestPaint = Paint()
      ..color = const Color(0xFF854D0E).withValues(alpha: 0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round;

    final nestY = size.height - (unit * 2.4);
    for (int i = -3; i <= 3; i++) {
      canvas.drawLine(
        Offset(center.dx + (i * unit * 1.3) - 8,
            nestY + (math.sin(i * 1.2) * 3)),
        Offset(center.dx + (i * unit * 1.3) + 8,
            nestY - (math.cos(i * 1.2) * 3)),
        nestPaint,
      );
    }

    canvas.save();
    final rockAngle =
        math.sin(animValue * 2 * math.pi) * (isFeeding ? 0.12 : 0.05);
    canvas.translate(eggCenter.dx, eggCenter.dy + (unit * 4));
    canvas.rotate(rockAngle);
    canvas.translate(-eggCenter.dx, -(eggCenter.dy + (unit * 4)));

    final eggPath = Path()
      ..moveTo(eggCenter.dx, eggCenter.dy - (unit * 6.5))
      ..cubicTo(
          eggCenter.dx + (unit * 5.2),
          eggCenter.dy - (unit * 6.0),
          eggCenter.dx + (unit * 5.0),
          eggCenter.dy + (unit * 4.5),
          eggCenter.dx,
          eggCenter.dy + (unit * 4.5))
      ..cubicTo(
          eggCenter.dx - (unit * 5.0),
          eggCenter.dy + (unit * 4.5),
          eggCenter.dx - (unit * 5.2),
          eggCenter.dy - (unit * 6.0),
          eggCenter.dx,
          eggCenter.dy - (unit * 6.5))
      ..close();
    canvas.drawPath(eggPath, eggPaint);

    final bandPaint = Paint()
      ..color = species.secondaryColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4;
    for (int i = -1; i <= 1; i++) {
      final y = eggCenter.dy + i * unit * 1.5;
      final path = Path()
        ..moveTo(eggCenter.dx - unit * 4.0, y - unit * 0.5)
        ..quadraticBezierTo(eggCenter.dx, y + unit * 1.0,
            eggCenter.dx + unit * 4.0, y - unit * 0.5);
      canvas.drawPath(path, bandPaint);
    }

    _paintSpeciesMarkings(canvas, size, center, unit, PetStage.egg);

    final shellHighlight = Paint()
      ..color = Colors.white.withValues(alpha: 0.35)
      ..style = PaintingStyle.fill;
    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(
              eggCenter.dx - (unit * 2.2), eggCenter.dy - (unit * 2.8)),
          width: unit * 1.8,
          height: unit * 3.2),
      shellHighlight,
    );

    _paintCrack(canvas, eggCenter, unit, const Color(0xFFFEF08A),
        const Color(0xFFF59E0B));
    canvas.restore();
  }

  void _paintCrystallineEgg(
      Canvas canvas, Size size, Offset center, double unit) {
    final eggCenter = Offset(center.dx, center.dy + (unit * 0.5));
    final eggPaint = Paint()
      ..color = species.baseColor
      ..style = PaintingStyle.fill;

    final shardPaint = Paint()
      ..color = species.secondaryColor.withValues(alpha: 0.8);
    final nestY = size.height - (unit * 2.0);
    for (int i = -1; i <= 1; i++) {
      final x = center.dx + i * unit * 2.0;
      final path = Path()
        ..moveTo(x, nestY)
        ..lineTo(x - unit * 1.0, nestY + unit * 1.5)
        ..lineTo(x + unit * 1.0, nestY + unit * 1.5)
        ..close();
      canvas.drawPath(path, shardPaint);
    }

    canvas.save();
    final rockAngle =
        math.sin(animValue * 2 * math.pi) * (isFeeding ? 0.12 : 0.05);
    canvas.translate(eggCenter.dx, eggCenter.dy + (unit * 4));
    canvas.rotate(rockAngle);
    canvas.translate(-eggCenter.dx, -(eggCenter.dy + (unit * 4)));

    final eggPath = Path()
      ..moveTo(eggCenter.dx, eggCenter.dy - (unit * 5.5))
      ..cubicTo(
          eggCenter.dx + (unit * 6.5),
          eggCenter.dy - (unit * 5.0),
          eggCenter.dx + (unit * 6.0),
          eggCenter.dy + (unit * 4.0),
          eggCenter.dx,
          eggCenter.dy + (unit * 4.0))
      ..cubicTo(
          eggCenter.dx - (unit * 6.0),
          eggCenter.dy + (unit * 4.0),
          eggCenter.dx - (unit * 6.5),
          eggCenter.dy - (unit * 5.0),
          eggCenter.dx,
          eggCenter.dy - (unit * 5.5))
      ..close();
    canvas.drawPath(eggPath, eggPaint);

    final facetPaint = Paint()
      ..color = species.secondaryColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    final fPath = Path()
      ..moveTo(eggCenter.dx, eggCenter.dy - unit * 5.5)
      ..lineTo(eggCenter.dx - unit * 3.0, eggCenter.dy - unit * 2.0)
      ..lineTo(eggCenter.dx + unit * 3.0, eggCenter.dy - unit * 2.0)
      ..close()
      ..moveTo(eggCenter.dx - unit * 3.0, eggCenter.dy - unit * 2.0)
      ..lineTo(eggCenter.dx, eggCenter.dy + unit * 4.0)
      ..lineTo(eggCenter.dx + unit * 3.0, eggCenter.dy - unit * 2.0)
      ..moveTo(eggCenter.dx - unit * 5.5, eggCenter.dy + unit * 1.0)
      ..lineTo(eggCenter.dx - unit * 3.0, eggCenter.dy - unit * 2.0)
      ..moveTo(eggCenter.dx + unit * 5.5, eggCenter.dy + unit * 1.0)
      ..lineTo(eggCenter.dx + unit * 3.0, eggCenter.dy - unit * 2.0)
      ..moveTo(eggCenter.dx - unit * 5.5, eggCenter.dy + unit * 1.0)
      ..lineTo(eggCenter.dx, eggCenter.dy + unit * 4.0)
      ..moveTo(eggCenter.dx + unit * 5.5, eggCenter.dy + unit * 1.0)
      ..lineTo(eggCenter.dx, eggCenter.dy + unit * 4.0);
    canvas.drawPath(fPath, facetPaint);

    _paintSpeciesMarkings(canvas, size, center, unit, PetStage.egg);

    final shellHighlight = Paint()
      ..color = Colors.white.withValues(alpha: 0.35)
      ..style = PaintingStyle.fill;
    final hPath = Path()
      ..moveTo(eggCenter.dx - unit * 2.0, eggCenter.dy - unit * 4.0)
      ..lineTo(eggCenter.dx - unit * 1.0, eggCenter.dy - unit * 2.5)
      ..lineTo(eggCenter.dx - unit * 2.5, eggCenter.dy - unit * 1.5)
      ..lineTo(eggCenter.dx - unit * 3.5, eggCenter.dy - unit * 3.0)
      ..close();
    canvas.drawPath(hPath, shellHighlight);

    _paintCrack(
        canvas, eggCenter, unit, Colors.white, const Color(0xFF7DD3FC));
    canvas.restore();
  }

  void _paintArcaneEgg(Canvas canvas, Size size, Offset center, double unit) {
    final eggCenter = Offset(center.dx, center.dy + (unit * 0.5) - (unit * 0.8));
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
          eggCenter.dy + (unit * 4.5))
      ..cubicTo(
          eggCenter.dx - (unit * 4.5),
          eggCenter.dy + (unit * 4.5),
          eggCenter.dx - (unit * 4.0),
          eggCenter.dy - (unit * 5.0),
          eggCenter.dx,
          eggCenter.dy - (unit * 7.5))
      ..close();
    canvas.drawPath(eggPath, eggPaint);

    final runePaint = Paint()
      ..color = species.secondaryColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    canvas.drawArc(
        Rect.fromCenter(
            center: eggCenter, width: unit * 6.0, height: unit * 6.0),
        0.5,
        2.0,
        false,
        runePaint);
    canvas.drawArc(
        Rect.fromCenter(
            center: eggCenter, width: unit * 6.0, height: unit * 6.0),
        3.5,
        2.0,
        false,
        runePaint);

    canvas.drawArc(
        Rect.fromCenter(
            center: eggCenter, width: unit * 4.0, height: unit * 4.0),
        1.0,
        1.5,
        false,
        runePaint);
    canvas.drawArc(
        Rect.fromCenter(
            center: eggCenter, width: unit * 4.0, height: unit * 4.0),
        4.0,
        1.5,
        false,
        runePaint);

    _paintSpeciesMarkings(canvas, size, center, unit, PetStage.egg);

    final hPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawLine(Offset(eggCenter.dx - unit, eggCenter.dy),
        Offset(eggCenter.dx + unit, eggCenter.dy), hPaint);
    canvas.drawLine(Offset(eggCenter.dx, eggCenter.dy - unit),
        Offset(eggCenter.dx, eggCenter.dy + unit), hPaint);

    _paintCrack(canvas, eggCenter, unit, Colors.white, species.secondaryColor);
    canvas.restore();
  }

  void _paintSyntheticEgg(
      Canvas canvas, Size size, Offset center, double unit) {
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
          center: eggCenter, width: unit * 8.0, height: unit * 11.0),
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
        linePaint);
    canvas.drawLine(
        Offset(eggCenter.dx - unit * 4.0, eggCenter.dy + unit * 1.0),
        Offset(eggCenter.dx + unit * 4.0, eggCenter.dy + unit * 1.0),
        linePaint);

    canvas.drawRect(
        Rect.fromCenter(
            center: Offset(eggCenter.dx - unit * 3.0, eggCenter.dy),
            width: unit * 0.8,
            height: unit * 1.5),
        linePaint);
    canvas.drawRect(
        Rect.fromCenter(
            center: Offset(eggCenter.dx + unit * 3.0, eggCenter.dy),
            width: unit * 0.8,
            height: unit * 1.5),
        linePaint);

    final seamPaint = Paint()
      ..color = species.secondaryColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..maskFilter = const MaskFilter.blur(BlurStyle.solid, 3);
    canvas.drawLine(
        Offset(eggCenter.dx - unit * 2.0, eggCenter.dy - unit * 5.0),
        Offset(eggCenter.dx + unit * 2.0, eggCenter.dy - unit * 5.0),
        seamPaint);
    canvas.drawLine(
        Offset(eggCenter.dx - unit * 2.0, eggCenter.dy + unit * 5.0),
        Offset(eggCenter.dx + unit * 2.0, eggCenter.dy + unit * 5.0),
        seamPaint);

    _paintSpeciesMarkings(canvas, size, center, unit, PetStage.egg);

    final scanPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.3)
      ..style = PaintingStyle.fill;
    canvas.drawRect(
        Rect.fromCenter(
            center: Offset(eggCenter.dx, eggCenter.dy - unit * 3.0),
            width: unit * 8.0,
            height: unit * 0.8),
        scanPaint);

    _paintCrack(canvas, eggCenter, unit, Colors.white, species.secondaryColor);
    canvas.restore();
  }

  void _paintSpeciesMarkings(Canvas canvas, Size size, Offset center,
      double unit, PetStage stage) {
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
      tailCenter =
          Offset(center.dx - (babyUnit * 4.2), center.dy + (babyUnit * 2.5));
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
                    headCenter.dy + yOffset + unit * s * 0.6)
                ..lineTo(
                    headCenter.dx + xOffset + (dir * unit * s * 0.4),
                    headCenter.dy + yOffset + unit * s * 0.6)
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
              tuftPaint);
        }
        if (stage != PetStage.egg) {
          final leafPaint = Paint()
            ..color = species.secondaryColor.withValues(alpha: 0.7);
          final path = Path()
            ..moveTo(bodyCenter.dx, bodyCenter.dy - unit * s)
            ..quadraticBezierTo(bodyCenter.dx + unit * s, bodyCenter.dy,
                bodyCenter.dx, bodyCenter.dy + unit * s)
            ..quadraticBezierTo(bodyCenter.dx - unit * s, bodyCenter.dy,
                bodyCenter.dx, bodyCenter.dy - unit * s)
            ..close();
          canvas.drawPath(path, leafPaint);
        }
        break;
      case PetSpecies.snowLeopard:
        final spotPaint = Paint()
          ..color = species.secondaryColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = unit * s * 0.3;
        final spotFill = Paint()
          ..color = species.secondaryColor.withValues(alpha: 0.5);
        final offsets = [
          Offset(bodyCenter.dx - unit * s * 2, bodyCenter.dy - unit * s),
          Offset(bodyCenter.dx + unit * s * 2, bodyCenter.dy - unit * s * 0.5),
          Offset(bodyCenter.dx - unit * s * 1.5, bodyCenter.dy + unit * s * 1.5),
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
            ..moveTo(bodyCenter.dx + dir * unit * s * 2.5,
                bodyCenter.dy - unit * s * 1.5)
            ..lineTo(bodyCenter.dx + dir * unit * s * 3.5,
                bodyCenter.dy - unit * s * 0.5)
            ..lineTo(bodyCenter.dx + dir * unit * s * 2.5, bodyCenter.dy)
            ..lineTo(bodyCenter.dx + dir * unit * s * 3.5,
                bodyCenter.dy + unit * s * 1.5);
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
              bodyCenter.dx - unit * s * 3, bodyCenter.dy - unit * s * 2);
          path.quadraticBezierTo(
              bodyCenter.dx - unit * s * 2,
              bodyCenter.dy - unit * s * 4,
              bodyCenter.dx,
              bodyCenter.dy - unit * s * 1.5);
          path.quadraticBezierTo(
              bodyCenter.dx + unit * s * 2,
              bodyCenter.dy - unit * s * 4,
              bodyCenter.dx + unit * s * 3,
              bodyCenter.dy - unit * s * 2);
          path.quadraticBezierTo(
              bodyCenter.dx,
              bodyCenter.dy + unit * s * 1,
              bodyCenter.dx - unit * s * 3,
              bodyCenter.dy - unit * s * 2);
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
            center: bodyCenter, width: unit * s * 11, height: unit * s * 10);
        for (double i = 0; i < math.pi * 2; i += math.pi / 8) {
          final px = bodyCenter.dx + math.cos(i) * rect.width / 2;
          final py = bodyCenter.dy + math.sin(i) * rect.height / 2;
          canvas.drawCircle(Offset(px, py), unit * s * 0.2,
              dashPaint..style = PaintingStyle.fill);
        }
        break;
      case PetSpecies.tideSerpent:
        for (int i = -1; i <= 1; i++) {
          final path = Path()
            ..moveTo(
                bodyCenter.dx - unit * s * 1.5,
                bodyCenter.dy +
                    i * unit * s * 1.5 -
                    unit * s * 0.5)
            ..lineTo(
                bodyCenter.dx,
                bodyCenter.dy +
                    i * unit * s * 1.5 +
                    unit * s * 0.5)
            ..lineTo(
                bodyCenter.dx + unit * s * 1.5,
                bodyCenter.dy +
                    i * unit * s * 1.5 -
                    unit * s * 0.5);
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
          Offset(bodyCenter.dx - unit * s * 2.5,
              bodyCenter.dy - unit * s * 0.8),
          Offset(bodyCenter.dx + unit * s * 2.5,
              bodyCenter.dy - unit * s * 0.8),
          barPaint,
        );
        canvas.drawLine(
          Offset(bodyCenter.dx - unit * s * 2.5,
              bodyCenter.dy + unit * s * 0.8),
          Offset(bodyCenter.dx + unit * s * 2.5,
              bodyCenter.dy + unit * s * 0.8),
          barPaint,
        );
        break;
      case PetSpecies.voidDrake:
        if (stage != PetStage.egg) {
          final hornPath = Path()
            ..moveTo(
                headCenter.dx - unit * s * 0.8, headCenter.dy - unit * s * 3.5)
            ..lineTo(headCenter.dx, headCenter.dy - unit * s * 5.0)
            ..lineTo(
                headCenter.dx + unit * s * 0.8, headCenter.dy - unit * s * 3.5)
            ..close();
          canvas.drawPath(hornPath, secondaryPaint);
        }
        final crackPath = Path()
          ..moveTo(
              bodyCenter.dx - unit * s * 1.5, bodyCenter.dy - unit * s * 2)
          ..lineTo(
              bodyCenter.dx - unit * s * 0.5, bodyCenter.dy - unit * s * 0.5)
          ..lineTo(
              bodyCenter.dx - unit * s * 2.0, bodyCenter.dy + unit * s * 0.5)
          ..lineTo(
              bodyCenter.dx - unit * s * 1.0, bodyCenter.dy + unit * s * 2.5);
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
          Offset(
              bodyCenter.dx - unit * s * 1.5, bodyCenter.dy - unit * s * 2),
          circuitPaint,
        );
        canvas.drawLine(
          Offset(bodyCenter.dx + unit * s * 1.5, bodyCenter.dy),
          Offset(
              bodyCenter.dx + unit * s * 1.5, bodyCenter.dy + unit * s * 2),
          circuitPaint,
        );
        canvas.drawCircle(Offset(bodyCenter.dx - unit * s * 3, bodyCenter.dy),
            unit * s * 0.6, secondaryPaint);
        canvas.drawCircle(Offset(bodyCenter.dx + unit * s * 3, bodyCenter.dy),
            unit * s * 0.6, secondaryPaint);
        canvas.drawCircle(
            Offset(bodyCenter.dx - unit * s * 1.5,
                bodyCenter.dy - unit * s * 2),
            unit * s * 0.6,
            secondaryPaint);
        canvas.drawCircle(
            Offset(bodyCenter.dx + unit * s * 1.5,
                bodyCenter.dy + unit * s * 2),
            unit * s * 0.6,
            secondaryPaint);
        break;
    }
  }

  void _paintHatchling(Canvas canvas, Size size, Offset center, double unit) {
    final hatchUnit = unit * 0.82;
    final basePaint = Paint()..color = species.baseColor;
    final secondaryPaint = Paint()..color = species.secondaryColor;
    final whitePaint = Paint()..color = const Color(0xFFF8FAFC);
    final darkPaint = Paint()..color = const Color(0xFF0F172A);
    final shellColor = species.baseColor;

    final nestPaint = Paint()
      ..color = const Color(0xFF854D0E).withValues(alpha: 0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round;

    final nestY = size.height - (unit * 2.2);
    for (int i = -3; i <= 3; i++) {
      canvas.drawLine(
        Offset(center.dx + (i * unit * 1.3) - 8,
            nestY + (math.sin(i * 1.2) * 3)),
        Offset(center.dx + (i * unit * 1.3) + 8,
            nestY - (math.cos(i * 1.2) * 3)),
        nestPaint,
      );
    }

    final peekBob = math.sin(animValue * 2 * math.pi) * 2.5;
    final headCenter =
        Offset(center.dx, center.dy - (hatchUnit * 1.5) + peekBob);

    // Species-specific head appendages for hatchling
    switch (species) {
      case PetSpecies.stormEagle:
        // Golden lightning feather tuft
        final crestPath = Path()
          ..moveTo(headCenter.dx - hatchUnit * 1.5, headCenter.dy - hatchUnit * 3.8)
          ..lineTo(headCenter.dx - hatchUnit * 2.2, headCenter.dy - hatchUnit * 5.8)
          ..lineTo(headCenter.dx, headCenter.dy - hatchUnit * 4.2)
          ..lineTo(headCenter.dx + hatchUnit * 2.2, headCenter.dy - hatchUnit * 5.8)
          ..lineTo(headCenter.dx + hatchUnit * 1.5, headCenter.dy - hatchUnit * 3.8)
          ..close();
        canvas.drawPath(crestPath, secondaryPaint);
        break;
      case PetSpecies.voidDrake:
        // Tiny curved obsidian horns
        for (int dir in [-1, 1]) {
          final horn = Path()
            ..moveTo(headCenter.dx + dir * hatchUnit * 2.0, headCenter.dy - hatchUnit * 3.2)
            ..lineTo(headCenter.dx + dir * hatchUnit * 4.0, headCenter.dy - hatchUnit * 5.5)
            ..lineTo(headCenter.dx + dir * hatchUnit * 3.2, headCenter.dy - hatchUnit * 2.5)
            ..close();
          canvas.drawPath(horn, secondaryPaint);
        }
        break;
      case PetSpecies.tideSerpent:
        // Aquatic fin ears
        for (int dir in [-1, 1]) {
          final fin = Path()
            ..moveTo(headCenter.dx + dir * hatchUnit * 3.0, headCenter.dy - hatchUnit * 2.0)
            ..quadraticBezierTo(headCenter.dx + dir * hatchUnit * 5.2, headCenter.dy - hatchUnit * 3.5, headCenter.dx + dir * hatchUnit * 4.5, headCenter.dy)
            ..close();
          canvas.drawPath(fin, secondaryPaint);
        }
        break;
      case PetSpecies.crystalGolem:
        // Floating baby crystal prism on head
        final prism = Path()
          ..moveTo(headCenter.dx, headCenter.dy - hatchUnit * 5.5)
          ..lineTo(headCenter.dx + hatchUnit * 1.8, headCenter.dy - hatchUnit * 3.8)
          ..lineTo(headCenter.dx, headCenter.dy - hatchUnit * 2.5)
          ..lineTo(headCenter.dx - hatchUnit * 1.8, headCenter.dy - hatchUnit * 3.8)
          ..close();
        canvas.drawPath(prism, secondaryPaint);
        break;
      default:
        // Stylized fantasy ears
        final leftEarCenter = Offset(headCenter.dx - (hatchUnit * 3.2), headCenter.dy - (hatchUnit * 3.2));
        final rightEarCenter = Offset(headCenter.dx + (hatchUnit * 3.2), headCenter.dy - (hatchUnit * 3.2));
        canvas.drawCircle(leftEarCenter, hatchUnit * 1.8, basePaint);
        canvas.drawCircle(rightEarCenter, hatchUnit * 1.8, basePaint);
        canvas.drawCircle(leftEarCenter, hatchUnit * 1.0, whitePaint);
        canvas.drawCircle(rightEarCenter, hatchUnit * 1.0, whitePaint);
    }

    final headRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: headCenter,
        width: hatchUnit * 9.5,
        height: hatchUnit * 8.2,
      ),
      Radius.circular(hatchUnit * 4.0),
    );
    canvas.drawRRect(headRect, basePaint);

    final hatPaint = Paint()..color = shellColor.withValues(alpha: 0.95);
    final hatPath = Path()
      ..moveTo(headCenter.dx - (hatchUnit * 3.5),
          headCenter.dy - (hatchUnit * 3.0))
      ..quadraticBezierTo(
        headCenter.dx,
        headCenter.dy - (hatchUnit * 6.5),
        headCenter.dx + (hatchUnit * 3.5),
        headCenter.dy - (hatchUnit * 3.0),
      )
      ..lineTo(headCenter.dx + (hatchUnit * 2.0),
          headCenter.dy - (hatchUnit * 2.2))
      ..lineTo(headCenter.dx + (hatchUnit * 0.5),
          headCenter.dy - (hatchUnit * 3.0))
      ..lineTo(headCenter.dx - (hatchUnit * 1.0),
          headCenter.dy - (hatchUnit * 2.0))
      ..close();
    canvas.drawPath(hatPath, hatPaint);

    final leftEye = Offset(
        headCenter.dx - (hatchUnit * 1.8), headCenter.dy - (hatchUnit * 0.5));
    final rightEye = Offset(
        headCenter.dx + (hatchUnit * 1.8), headCenter.dy - (hatchUnit * 0.5));

    _paintEye(
        canvas, leftEye, hatchUnit * 1.0, darkPaint, whitePaint, isBlinking);
    _paintEye(
        canvas, rightEye, hatchUnit * 1.0, darkPaint, whitePaint, isBlinking);

    // Species-specific facial feature
    if (species == PetSpecies.stormEagle) {
      final beak = Path()
        ..moveTo(headCenter.dx - hatchUnit * 0.8, headCenter.dy + hatchUnit * 0.6)
        ..lineTo(headCenter.dx + hatchUnit * 0.8, headCenter.dy + hatchUnit * 0.6)
        ..lineTo(headCenter.dx, headCenter.dy + hatchUnit * 1.8)
        ..close();
      canvas.drawPath(beak, secondaryPaint);
    } else if (species == PetSpecies.crystalGolem) {
      final gem = Path()
        ..moveTo(headCenter.dx, headCenter.dy + hatchUnit * 0.3)
        ..lineTo(headCenter.dx + hatchUnit * 0.6, headCenter.dy + hatchUnit * 1.0)
        ..lineTo(headCenter.dx, headCenter.dy + hatchUnit * 1.7)
        ..lineTo(headCenter.dx - hatchUnit * 0.6, headCenter.dy + hatchUnit * 1.0)
        ..close();
      canvas.drawPath(gem, secondaryPaint);
    } else {
      canvas.drawCircle(Offset(headCenter.dx, headCenter.dy + (hatchUnit * 1.0)),
          hatchUnit * 0.38, darkPaint);
    }

    final shellPaint = Paint()
      ..color = species.baseColor
      ..style = PaintingStyle.fill;
    final shellCenter = Offset(center.dx, center.dy + (hatchUnit * 3.5));

    final bottomShell = Path()
      ..moveTo(shellCenter.dx - (hatchUnit * 5.2),
          shellCenter.dy - (hatchUnit * 2.0))
      ..lineTo(shellCenter.dx - (hatchUnit * 3.2),
          shellCenter.dy - (hatchUnit * 0.6))
      ..lineTo(shellCenter.dx - (hatchUnit * 1.8),
          shellCenter.dy - (hatchUnit * 2.2))
      ..lineTo(shellCenter.dx, shellCenter.dy - (hatchUnit * 0.8))
      ..lineTo(shellCenter.dx + (hatchUnit * 1.8),
          shellCenter.dy - (hatchUnit * 2.2))
      ..lineTo(shellCenter.dx + (hatchUnit * 3.2),
          shellCenter.dy - (hatchUnit * 0.6))
      ..lineTo(shellCenter.dx + (hatchUnit * 5.2),
          shellCenter.dy - (hatchUnit * 2.0))
      ..cubicTo(
        shellCenter.dx + (hatchUnit * 5.2),
        shellCenter.dy + (hatchUnit * 4.0),
        shellCenter.dx + (hatchUnit * 4.0),
        shellCenter.dy + (hatchUnit * 4.8),
        shellCenter.dx,
        shellCenter.dy + (hatchUnit * 4.8),
      )
      ..cubicTo(
        shellCenter.dx - (hatchUnit * 4.0),
        shellCenter.dy + (hatchUnit * 4.8),
        shellCenter.dx - (hatchUnit * 5.2),
        shellCenter.dy + (hatchUnit * 4.0),
        shellCenter.dx - (hatchUnit * 5.2),
        shellCenter.dy - (hatchUnit * 2.0),
      )
      ..close();
    canvas.drawPath(bottomShell, shellPaint);

    final bandPaint = Paint()
      ..color = species.secondaryColor.withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeJoin = StrokeJoin.round;
    final bandPath = Path();
    for (double x = -3.5; x <= 3.5; x += 1.4) {
      final px = shellCenter.dx + (x * hatchUnit);
      final py = shellCenter.dy +
          ((x.toInt() % 2 == 0) ? hatchUnit * 1.8 : hatchUnit * 0.6);
      if (x == -3.5) {
        bandPath.moveTo(px, py);
      } else {
        bandPath.lineTo(px, py);
      }
    }
    canvas.drawPath(bandPath, bandPaint);

    _paintSpeciesMarkings(canvas, size, center, unit, PetStage.hatchling);

    final leftPaw = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(headCenter.dx - (hatchUnit * 2.2),
            shellCenter.dy - (hatchUnit * 1.5)),
        width: hatchUnit * 1.8,
        height: hatchUnit * 1.4,
      ),
      Radius.circular(hatchUnit * 0.7),
    );
    final rightPaw = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(headCenter.dx + (hatchUnit * 2.2),
            shellCenter.dy - (hatchUnit * 1.5)),
        width: hatchUnit * 1.8,
        height: hatchUnit * 1.4,
      ),
      Radius.circular(hatchUnit * 0.7),
    );
    canvas.drawRRect(leftPaw, secondaryPaint);
    canvas.drawRRect(rightPaw, secondaryPaint);
  }

  void _paintBaby(Canvas canvas, Size size, Offset center, double unit) {
    _paintCreature(canvas, size, center, unit, scale: 0.78, isAdult: false);
  }

  void _paintCreature(
    Canvas canvas,
    Size size,
    Offset center,
    double unit, {
    required double scale,
    bool isAdult = false,
  }) {
    final sUnit = unit * scale;
    final basePaint = Paint()..color = species.baseColor;
    final secondaryPaint = Paint()..color = species.secondaryColor;
    final whitePaint = Paint()..color = const Color(0xFFF8FAFC);
    final darkPaint = Paint()..color = const Color(0xFF0F172A);

    switch (species) {
      case PetSpecies.stormEagle:
        _paintStormEagle(canvas, center, sUnit, basePaint, secondaryPaint, whitePaint, darkPaint, isAdult);
        break;
      case PetSpecies.voidDrake:
        _paintVoidDrake(canvas, center, sUnit, basePaint, secondaryPaint, whitePaint, darkPaint, isAdult);
        break;
      case PetSpecies.tideSerpent:
        _paintTideSerpent(canvas, center, sUnit, basePaint, secondaryPaint, whitePaint, darkPaint, isAdult);
        break;
      case PetSpecies.crystalGolem:
        _paintCrystalGolem(canvas, center, sUnit, basePaint, secondaryPaint, whitePaint, darkPaint, isAdult);
        break;
      case PetSpecies.cyberLynx:
        _paintCyberLynx(canvas, center, sUnit, basePaint, secondaryPaint, whitePaint, darkPaint, isAdult);
        break;
      case PetSpecies.emberWolf:
        _paintEmberWolf(canvas, center, sUnit, basePaint, secondaryPaint, whitePaint, darkPaint, isAdult);
        break;
      case PetSpecies.phantomCat:
        _paintPhantomCat(canvas, center, sUnit, basePaint, secondaryPaint, whitePaint, darkPaint, isAdult);
        break;
      case PetSpecies.forestFox:
        _paintForestFox(canvas, center, sUnit, basePaint, secondaryPaint, whitePaint, darkPaint, isAdult);
        break;
      case PetSpecies.ironBear:
        _paintIronBear(canvas, center, sUnit, basePaint, secondaryPaint, whitePaint, darkPaint, isAdult);
        break;
      case PetSpecies.snowLeopard:
        _paintSnowLeopard(canvas, center, sUnit, basePaint, secondaryPaint, whitePaint, darkPaint, isAdult);
        break;
      case PetSpecies.redPanda:
        _paintRedPanda(canvas, center, sUnit, basePaint, secondaryPaint, whitePaint, darkPaint, isAdult);
        break;
    }
  }

  // 1. Storm Eagle: Avian Lightning Raptor (Wings, Beak, Crest, Talons)
  void _paintStormEagle(Canvas canvas, Offset center, double u, Paint base, Paint sec, Paint white, Paint dark, bool isAdult) {
    final goldPaint = Paint()..color = const Color(0xFFFDE047);
    final headCenter = Offset(center.dx, center.dy - u * 2.2);

    // Lightning Tail Feathers
    final tailPath = Path()
      ..moveTo(center.dx, center.dy + u * 3.5)
      ..lineTo(center.dx - u * 2.5, center.dy + u * 6.5)
      ..lineTo(center.dx - u * 0.8, center.dy + u * 5.5)
      ..lineTo(center.dx, center.dy + u * 7.5)
      ..lineTo(center.dx + u * 0.8, center.dy + u * 5.5)
      ..lineTo(center.dx + u * 2.5, center.dy + u * 6.5)
      ..close();
    canvas.drawPath(tailPath, goldPaint);

    // Sweeping Aerodynamic Wings
    for (int dir in [-1, 1]) {
      final wingFlap = math.sin(breathOffset * 0.5) * 0.1;
      canvas.save();
      canvas.translate(center.dx + dir * u * 3.0, center.dy);
      canvas.rotate(dir * wingFlap);
      canvas.translate(-(center.dx + dir * u * 3.0), -center.dy);

      final wingPath = Path()
        ..moveTo(center.dx + dir * u * 2.5, center.dy - u * 1.5)
        ..cubicTo(
          center.dx + dir * u * 6.5, center.dy - u * 4.5,
          center.dx + dir * u * 8.5, center.dy - u * 1.5,
          center.dx + dir * u * 7.5, center.dy + u * 2.5,
        )
        ..lineTo(center.dx + dir * u * 5.5, center.dy + u * 1.5)
        ..lineTo(center.dx + dir * u * 4.5, center.dy + u * 3.0)
        ..lineTo(center.dx + dir * u * 3.0, center.dy + u * 2.0)
        ..close();
      canvas.drawPath(wingPath, base);

      // Electric Wing Feathers
      final featherPath = Path()
        ..moveTo(center.dx + dir * u * 4.5, center.dy + u * 0.5)
        ..lineTo(center.dx + dir * u * 7.5, center.dy + u * 2.5)
        ..lineTo(center.dx + dir * u * 5.5, center.dy + u * 1.5)
        ..close();
      canvas.drawPath(featherPath, goldPaint);
      canvas.restore();
    }

    // Raptor Torso
    final bodyRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(center.dx, center.dy + u * 1.5), width: u * 6.5, height: u * 7.0),
      Radius.circular(u * 3.2),
    );
    canvas.drawRRect(bodyRect, base);

    // Golden Chest Crest
    final crestPath = Path()
      ..moveTo(center.dx - u * 1.8, center.dy - u * 0.5)
      ..lineTo(center.dx, center.dy + u * 2.8)
      ..lineTo(center.dx + u * 1.8, center.dy - u * 0.5)
      ..lineTo(center.dx, center.dy + u * 0.8)
      ..close();
    canvas.drawPath(crestPath, goldPaint);

    // Raptor Head with Crown Crest
    final crownPath = Path()
      ..moveTo(headCenter.dx - u * 2.5, headCenter.dy - u * 2.0)
      ..lineTo(headCenter.dx, headCenter.dy - u * 5.8)
      ..lineTo(headCenter.dx + u * 2.5, headCenter.dy - u * 2.0)
      ..close();
    canvas.drawPath(crownPath, goldPaint);

    final headRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: headCenter, width: u * 7.2, height: u * 6.2),
      Radius.circular(u * 3.1),
    );
    canvas.drawRRect(headRect, base);

    // Focused Raptor Eyes
    _paintEye(canvas, Offset(headCenter.dx - u * 1.8, headCenter.dy - u * 0.5), u * 0.75, dark, white, isBlinking, isFierce: true);
    _paintEye(canvas, Offset(headCenter.dx + u * 1.8, headCenter.dy - u * 0.5), u * 0.75, dark, white, isBlinking, isFierce: true);

    // Hooked Golden Beak
    final beakPath = Path()
      ..moveTo(headCenter.dx - u * 1.2, headCenter.dy + u * 0.4)
      ..lineTo(headCenter.dx + u * 1.2, headCenter.dy + u * 0.4)
      ..lineTo(headCenter.dx, headCenter.dy + u * 2.6)
      ..close();
    canvas.drawPath(beakPath, goldPaint);

    // Sharp Talons
    for (int dir in [-1, 1]) {
      final talonX = center.dx + dir * u * 2.0;
      final talonY = center.dy + u * 5.0;
      canvas.drawLine(Offset(talonX, talonY), Offset(talonX - u * 0.6, talonY + u * 1.2), goldPaint..strokeWidth = 2.4);
      canvas.drawLine(Offset(talonX, talonY), Offset(talonX, talonY + u * 1.4), goldPaint..strokeWidth = 2.4);
      canvas.drawLine(Offset(talonX, talonY), Offset(talonX + u * 0.6, talonY + u * 1.2), goldPaint..strokeWidth = 2.4);
    }
  }

  // 2. Void Drake: Cosmic Dragon (Curved Horns, Bat Wings, Blade Tail, Dark Flames)
  void _paintVoidDrake(Canvas canvas, Offset center, double u, Paint base, Paint sec, Paint white, Paint dark, bool isAdult) {
    final headCenter = Offset(center.dx, center.dy - u * 2.0);

    // Spined Dragon Tail with Arrowhead Blade
    final tailPath = Path()
      ..moveTo(center.dx - u * 1.5, center.dy + u * 3.0)
      ..cubicTo(
        center.dx - u * 6.5, center.dy + u * 2.5,
        center.dx - u * 7.5, center.dy - u * 1.0,
        center.dx - u * 6.0, center.dy - u * 2.5,
      )
      ..lineTo(center.dx - u * 7.5, center.dy - u * 4.0) // Arrow blade tip
      ..lineTo(center.dx - u * 4.8, center.dy - u * 2.8)
      ..close();
    canvas.drawPath(tailPath, sec);

    // Sweeping Draconic Bat Wings
    for (int dir in [-1, 1]) {
      final wingPath = Path()
        ..moveTo(center.dx + dir * u * 2.0, center.dy - u * 0.5)
        ..lineTo(center.dx + dir * u * 7.5, center.dy - u * 5.0) // Upper wing tip
        ..lineTo(center.dx + dir * u * 6.0, center.dy - u * 1.5)
        ..lineTo(center.dx + dir * u * 8.0, center.dy + u * 0.5)
        ..lineTo(center.dx + dir * u * 5.5, center.dy + u * 1.5)
        ..lineTo(center.dx + dir * u * 6.5, center.dy + u * 3.0)
        ..lineTo(center.dx + dir * u * 2.5, center.dy + u * 2.0)
        ..close();
      canvas.drawPath(wingPath, sec..style = PaintingStyle.fill);

      final wingBone = Path()
        ..moveTo(center.dx + dir * u * 2.0, center.dy - u * 0.5)
        ..lineTo(center.dx + dir * u * 7.5, center.dy - u * 5.0);
      canvas.drawPath(wingBone, Paint()..color = Colors.black..strokeWidth = 2.4..style = PaintingStyle.stroke);
    }

    // Dragon Torso
    final bodyRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(center.dx, center.dy + u * 1.5), width: u * 7.2, height: u * 7.5),
      Radius.circular(u * 3.4),
    );
    canvas.drawRRect(bodyRect, base);

    // Segmented Underbelly Plates
    for (int i = 0; i < 3; i++) {
      final plateY = center.dy - u * 0.5 + (i * u * 1.6);
      final plate = Path()
        ..moveTo(center.dx - u * 1.8, plateY)
        ..lineTo(center.dx, plateY + u * 1.0)
        ..lineTo(center.dx + u * 1.8, plateY)
        ..close();
      canvas.drawPath(plate, sec);
    }

    // Curved Draconic Horns
    for (int dir in [-1, 1]) {
      final hornPath = Path()
        ..moveTo(headCenter.dx + dir * u * 1.8, headCenter.dy - u * 2.0)
        ..cubicTo(
          headCenter.dx + dir * u * 4.0, headCenter.dy - u * 4.5,
          headCenter.dx + dir * u * 5.0, headCenter.dy - u * 6.0,
          headCenter.dx + dir * u * 3.5, headCenter.dy - u * 7.0,
        )
        ..lineTo(headCenter.dx + dir * u * 1.0, headCenter.dy - u * 2.5)
        ..close();
      canvas.drawPath(hornPath, Paint()..color = const Color(0xFF0F172A));

      // Glowing Horn Tip
      canvas.drawCircle(Offset(headCenter.dx + dir * u * 3.5, headCenter.dy - u * 7.0), u * 0.6, sec);
    }

    // Draconic Head
    final headPath = Path()
      ..moveTo(headCenter.dx - u * 3.6, headCenter.dy - u * 1.5)
      ..lineTo(headCenter.dx - u * 2.2, headCenter.dy + u * 2.4)
      ..lineTo(headCenter.dx, headCenter.dy + u * 3.2)
      ..lineTo(headCenter.dx + u * 2.2, headCenter.dy + u * 2.4)
      ..lineTo(headCenter.dx + u * 3.6, headCenter.dy - u * 1.5)
      ..lineTo(headCenter.dx, headCenter.dy - u * 3.0)
      ..close();
    canvas.drawPath(headPath, base);

    // Fierce Slit Dragon Eyes
    _paintEye(canvas, Offset(headCenter.dx - u * 1.6, headCenter.dy - u * 0.2), u * 0.75, dark, white, isBlinking, isFierce: true);
    _paintEye(canvas, Offset(headCenter.dx + u * 1.6, headCenter.dy - u * 0.2), u * 0.75, dark, white, isBlinking, isFierce: true);

    // Strong Draconic Limbs and Claws
    for (int dir in [-1, 1]) {
      // Muscular hind thigh
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(center.dx + dir * u * 3.4, center.dy + u * 3.6),
          width: u * 3.2,
          height: u * 4.4,
        ),
        base,
      );
      // Foreleg and sharp talons
      final legPath = Path()
        ..moveTo(center.dx + dir * u * 2.8, center.dy + u * 4.0)
        ..lineTo(center.dx + dir * u * 2.4, center.dy + u * 6.6)
        ..lineTo(center.dx + dir * u * 3.6, center.dy + u * 6.6)
        ..close();
      canvas.drawPath(legPath, base);

      // Sharp Talon Claws
      final talonPaint = Paint()..color = const Color(0xFF0F172A)..strokeWidth = 2.4..strokeCap = StrokeCap.round;
      final footX = center.dx + dir * u * 3.0;
      final footY = center.dy + u * 6.6;
      canvas.drawLine(Offset(footX, footY), Offset(footX - u * 0.7, footY + u * 0.8), talonPaint);
      canvas.drawLine(Offset(footX, footY), Offset(footX, footY + u * 1.0), talonPaint);
      canvas.drawLine(Offset(footX, footY), Offset(footX + u * 0.7, footY + u * 0.8), talonPaint);
      canvas.drawCircle(Offset(footX, footY), u * 0.5, sec);
    }
  }

  // 3. Tide Serpent: Oceanic Leviathan (S-Curves, Fin Horns, Forehead Pearl, Wave Fluke)
  void _paintTideSerpent(Canvas canvas, Offset center, double u, Paint base, Paint sec, Paint white, Paint dark, bool isAdult) {
    final pearlPaint = Paint()..color = const Color(0xFFFDE047);
    final waveY = math.sin(breathOffset * 0.6) * u * 0.8;

    // Serpentine Coiled Body (S-Curve path)
    final serpentBody = Path()
      ..moveTo(center.dx, center.dy - u * 2.5)
      ..cubicTo(
        center.dx + u * 4.5, center.dy - u * 0.5,
        center.dx + u * 4.0, center.dy + u * 3.5,
        center.dx, center.dy + u * 3.8,
      )
      ..cubicTo(
        center.dx - u * 4.0, center.dy + u * 4.2,
        center.dx - u * 5.5, center.dy + u * 6.5 + waveY,
        center.dx - u * 2.5, center.dy + u * 7.0 + waveY,
      );
    final bodyStroke = Paint()
      ..color = base.color
      ..style = PaintingStyle.stroke
      ..strokeWidth = u * 5.0
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(serpentBody, bodyStroke);

    // Bioluminescent Scale Belly
    final bellyStroke = Paint()
      ..color = const Color(0xFF5EEAD4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = u * 2.2
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(serpentBody, bellyStroke);

    // Wave Fluke Tail
    final flukePath = Path()
      ..moveTo(center.dx - u * 2.5, center.dy + u * 7.0 + waveY)
      ..cubicTo(
        center.dx - u * 5.5, center.dy + u * 6.0 + waveY,
        center.dx - u * 7.0, center.dy + u * 8.5 + waveY,
        center.dx - u * 4.5, center.dy + u * 9.5 + waveY,
      )
      ..lineTo(center.dx - u * 2.5, center.dy + u * 7.0 + waveY)
      ..cubicTo(
        center.dx - u * 0.5, center.dy + u * 8.5 + waveY,
        center.dx + u * 1.5, center.dy + u * 9.5 + waveY,
        center.dx - u * 0.5, center.dy + u * 7.2 + waveY,
      )
      ..close();
    canvas.drawPath(flukePath, sec);

    // Aquatic Fin Horns on Head
    final headCenter = Offset(center.dx, center.dy - u * 2.5);
    for (int dir in [-1, 1]) {
      final finPath = Path()
        ..moveTo(headCenter.dx + dir * u * 2.0, headCenter.dy - u * 1.0)
        ..lineTo(headCenter.dx + dir * u * 5.5, headCenter.dy - u * 4.5)
        ..lineTo(headCenter.dx + dir * u * 3.5, headCenter.dy - u * 2.0)
        ..lineTo(headCenter.dx + dir * u * 5.0, headCenter.dy)
        ..close();
      canvas.drawPath(finPath, sec);
    }

    // Serpentine Head
    final headRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: headCenter, width: u * 6.8, height: u * 5.5),
      Radius.circular(u * 2.6),
    );
    canvas.drawRRect(headRect, base);

    // Forehead Ocean Pearl Gem
    canvas.drawCircle(Offset(headCenter.dx, headCenter.dy - u * 1.6), u * 0.9, pearlPaint);
    canvas.drawCircle(Offset(headCenter.dx - u * 0.2, headCenter.dy - u * 1.8), u * 0.3, Paint()..color = Colors.white);

    // Serene Aquatic Anime Eyes
    _paintEye(canvas, Offset(headCenter.dx - u * 1.6, headCenter.dy - u * 0.2), u * 0.75, dark, white, isBlinking);
    _paintEye(canvas, Offset(headCenter.dx + u * 1.6, headCenter.dy - u * 0.2), u * 0.75, dark, white, isBlinking);
  }

  // 4. Crystal Golem: Faceted Relic Titan (Diamond Core, Floating Prisms, Geometric Silhouette)
  void _paintCrystalGolem(Canvas canvas, Offset center, double u, Paint base, Paint sec, Paint white, Paint dark, bool isAdult) {
    final floatY = math.sin(animValue * 2 * math.pi) * u * 0.8;

    // Floating Levitating Shoulder Prisms
    for (int dir in [-1, 1]) {
      final prismCenter = Offset(center.dx + dir * u * 6.2, center.dy - u * 1.0 + dir * floatY);
      final prismPath = Path()
        ..moveTo(prismCenter.dx, prismCenter.dy - u * 2.2)
        ..lineTo(prismCenter.dx + u * 1.5, prismCenter.dy)
        ..lineTo(prismCenter.dx, prismCenter.dy + u * 2.2)
        ..lineTo(prismCenter.dx - u * 1.5, prismCenter.dy)
        ..close();
      canvas.drawPath(prismPath, sec);
      canvas.drawPath(prismPath, Paint()..color = Colors.white.withValues(alpha: 0.4)..style = PaintingStyle.stroke..strokeWidth = 1.2);
    }

    // Faceted Geometric Golem Torso (Hexagonal Rock)
    final torsoPath = Path()
      ..moveTo(center.dx, center.dy - u * 2.0)
      ..lineTo(center.dx + u * 4.2, center.dy - u * 0.5)
      ..lineTo(center.dx + u * 3.5, center.dy + u * 4.5)
      ..lineTo(center.dx, center.dy + u * 5.5)
      ..lineTo(center.dx - u * 3.5, center.dy + u * 4.5)
      ..lineTo(center.dx - u * 4.2, center.dy - u * 0.5)
      ..close();
    canvas.drawPath(torsoPath, base);

    // Glowing Central Runic Prism Core (Heart Eye)
    final coreCenter = Offset(center.dx, center.dy + u * 1.2);
    final corePath = Path()
      ..moveTo(coreCenter.dx, coreCenter.dy - u * 2.0)
      ..lineTo(coreCenter.dx + u * 1.8, coreCenter.dy)
      ..lineTo(coreCenter.dx, coreCenter.dy + u * 2.0)
      ..lineTo(coreCenter.dx - u * 1.8, coreCenter.dy)
      ..close();
    canvas.drawPath(corePath, Paint()..color = const Color(0xFF38BDF8));
    canvas.drawPath(corePath, Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 1.8);

    // Faceted Golem Head (Diamond Brow)
    final headCenter = Offset(center.dx, center.dy - u * 3.8);
    final headPath = Path()
      ..moveTo(headCenter.dx, headCenter.dy - u * 2.8)
      ..lineTo(headCenter.dx + u * 3.2, headCenter.dy)
      ..lineTo(headCenter.dx, headCenter.dy + u * 1.8)
      ..lineTo(headCenter.dx - u * 3.2, headCenter.dy)
      ..close();
    canvas.drawPath(headPath, base);

    // Single Central Ancient Relic Eye
    final eyeGlow = Paint()..color = const Color(0xFF67E8F9);
    canvas.drawCircle(Offset(headCenter.dx, headCenter.dy - u * 0.4), u * 1.1, eyeGlow);
    canvas.drawCircle(Offset(headCenter.dx, headCenter.dy - u * 0.4), u * 0.5, Paint()..color = Colors.white);

    // Heavy Faceted Boulder Arms and Crystal Fists
    for (int dir in [-1, 1]) {
      final armPath = Path()
        ..moveTo(center.dx + dir * u * 3.8, center.dy)
        ..lineTo(center.dx + dir * u * 5.6, center.dy + u * 2.2)
        ..lineTo(center.dx + dir * u * 4.8, center.dy + u * 5.0)
        ..lineTo(center.dx + dir * u * 3.2, center.dy + u * 4.2)
        ..close();
      canvas.drawPath(armPath, base);

      // Crystal Fist
      canvas.drawCircle(Offset(center.dx + dir * u * 4.8, center.dy + u * 5.2), u * 1.3, sec);
      canvas.drawCircle(Offset(center.dx + dir * u * 4.8, center.dy + u * 5.2), u * 0.7, Paint()..color = Colors.white);
    }

    // Heavy Stone Pillar Legs
    for (int dir in [-1, 1]) {
      final legPath = Path()
        ..moveTo(center.dx + dir * u * 1.2, center.dy + u * 4.8)
        ..lineTo(center.dx + dir * u * 3.2, center.dy + u * 4.8)
        ..lineTo(center.dx + dir * u * 3.4, center.dy + u * 7.2)
        ..lineTo(center.dx + dir * u * 1.0, center.dy + u * 7.2)
        ..close();
      canvas.drawPath(legPath, sec);
    }
  }

  // 5. Cyber Lynx: Neon Tech Feline (Cyber Visor, Circuit Lines, Split Plasma Tail)
  void _paintCyberLynx(Canvas canvas, Offset center, double u, Paint base, Paint sec, Paint white, Paint dark, bool isAdult) {
    final cyanPaint = Paint()..color = const Color(0xFF06B6D4);
    final headCenter = Offset(center.dx, center.dy - u * 1.8);

    // Twin Energetic Split Plasma Tails
    for (int dir in [-1, 1]) {
      final tailCurve = Path()
        ..moveTo(center.dx - u * 2.0, center.dy + u * 2.5)
        ..cubicTo(
          center.dx - u * 5.0, center.dy + u * 1.5,
          center.dx - u * 6.5, center.dy - u * 1.0 + (dir * u * 2.0),
          center.dx - u * 5.0, center.dy - u * 3.0 + (dir * u * 2.5),
        );
      canvas.drawPath(tailCurve, Paint()..color = base.color..style = PaintingStyle.stroke..strokeWidth = u * 1.6..strokeCap = StrokeCap.round);

      // Glowing Cyan Plasma Tip
      canvas.drawCircle(Offset(center.dx - u * 5.0, center.dy - u * 3.0 + (dir * u * 2.5)), u * 1.0, cyanPaint);
    }

    // Sleek Feline Body
    final bodyRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(center.dx, center.dy + u * 1.8), width: u * 8.2, height: u * 8.0),
      Radius.circular(u * 3.8),
    );
    canvas.drawRRect(bodyRect, base);

    // Tech Circuit Collar Lines
    final circuitPaint = Paint()..color = cyanPaint.color..style = PaintingStyle.stroke..strokeWidth = 2.0;
    canvas.drawLine(Offset(center.dx - u * 2.5, center.dy + u * 0.5), Offset(center.dx + u * 2.5, center.dy + u * 0.5), circuitPaint);
    canvas.drawLine(Offset(center.dx, center.dy + u * 0.5), Offset(center.dx, center.dy + u * 3.0), circuitPaint);

    // Angular Cybernetic Ears with Antenna Spikes
    for (int dir in [-1, 1]) {
      final earPath = Path()
        ..moveTo(headCenter.dx + dir * u * 1.5, headCenter.dy - u * 2.5)
        ..lineTo(headCenter.dx + dir * u * 3.8, headCenter.dy - u * 6.5)
        ..lineTo(headCenter.dx + dir * u * 4.2, headCenter.dy - u * 1.5)
        ..close();
      canvas.drawPath(earPath, base);

      // Neon Ear Tip
      final earTip = Path()
        ..moveTo(headCenter.dx + dir * u * 2.8, headCenter.dy - u * 4.8)
        ..lineTo(headCenter.dx + dir * u * 3.8, headCenter.dy - u * 6.5)
        ..lineTo(headCenter.dx + dir * u * 4.0, headCenter.dy - u * 4.5)
        ..close();
      canvas.drawPath(earTip, cyanPaint);
    }

    // Angular Lynx Head
    final headRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: headCenter, width: u * 9.6, height: u * 7.8),
      Radius.circular(u * 3.8),
    );
    canvas.drawRRect(headRect, base);

    // Holographic Cyber Visor Brow
    final visorPath = Path()
      ..moveTo(headCenter.dx - u * 3.2, headCenter.dy - u * 1.2)
      ..lineTo(headCenter.dx + u * 3.2, headCenter.dy - u * 1.2)
      ..lineTo(headCenter.dx + u * 2.6, headCenter.dy + u * 0.4)
      ..lineTo(headCenter.dx - u * 2.6, headCenter.dy + u * 0.4)
      ..close();
    canvas.drawPath(visorPath, cyanPaint);

    // Anime Eyes behind Visor
    _paintEye(canvas, Offset(headCenter.dx - u * 1.6, headCenter.dy - u * 0.4), u * 0.7, dark, white, isBlinking);
    _paintEye(canvas, Offset(headCenter.dx + u * 1.6, headCenter.dy - u * 0.4), u * 0.7, dark, white, isBlinking);

    // Cybernetic Limbs and Neon Paws
    for (int dir in [-1, 1]) {
      // Hind Haunches
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(center.dx + dir * u * 3.6, center.dy + u * 3.2),
          width: u * 3.0,
          height: u * 4.2,
        ),
        base,
      );

      // Front Forelegs
      final foreleg = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(center.dx + dir * u * 2.0, center.dy + u * 4.8),
          width: u * 1.8,
          height: u * 3.6,
        ),
        Radius.circular(u * 0.9),
      );
      canvas.drawRRect(foreleg, base);

      // Neon Cyber Paws with Glowing Toe Nodes
      final pawRect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(center.dx + dir * u * 2.2, center.dy + u * 6.2),
          width: u * 2.4,
          height: u * 1.6,
        ),
        Radius.circular(u * 0.8),
      );
      canvas.drawRRect(pawRect, cyanPaint);
      canvas.drawCircle(Offset(center.dx + dir * u * 2.2, center.dy + u * 6.2), u * 0.4, Paint()..color = Colors.white);
    }
  }

  // 6. Ember Wolf: Volcanic Flame Wolf (Flared Magma Mane, Blazing Tail, Obsidian Mask)
  void _paintEmberWolf(Canvas canvas, Offset center, double u, Paint base, Paint sec, Paint white, Paint dark, bool isAdult) {
    final flamePaint = Paint()..color = const Color(0xFFEA580C);
    final goldFlame = Paint()..color = const Color(0xFFFBBF24);
    final headCenter = Offset(center.dx, center.dy - u * 1.8);

    // Multi-Plume Blazing Flame Tail
    final flameSway = math.sin(animValue * 4 * math.pi) * u * 0.6;
    final tailPath = Path()
      ..moveTo(center.dx - u * 2.0, center.dy + u * 2.0)
      ..cubicTo(
        center.dx - u * 6.5, center.dy + u * 1.0,
        center.dx - u * 8.0, center.dy - u * 2.0 + flameSway,
        center.dx - u * 6.0, center.dy - u * 4.5 + flameSway,
      )
      ..lineTo(center.dx - u * 4.5, center.dy - u * 2.5)
      ..lineTo(center.dx - u * 5.5, center.dy - u * 0.5)
      ..close();
    canvas.drawPath(tailPath, flamePaint);
    canvas.drawCircle(Offset(center.dx - u * 5.5, center.dy - u * 2.5 + flameSway), u * 1.2, goldFlame);

    // Flared Magma Mane (Spiky anime flames around neck and shoulders)
    for (int dir in [-1, 1]) {
      final manePath = Path()
        ..moveTo(center.dx + dir * u * 2.5, center.dy - u * 3.0)
        ..lineTo(center.dx + dir * u * 6.2, center.dy - u * 1.5)
        ..lineTo(center.dx + dir * u * 4.0, center.dy)
        ..lineTo(center.dx + dir * u * 5.5, center.dy + u * 1.5)
        ..lineTo(center.dx + dir * u * 3.0, center.dy + u * 2.0)
        ..close();
      canvas.drawPath(manePath, flamePaint);
    }

    // Wolf Body
    final bodyRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(center.dx, center.dy + u * 1.8), width: u * 8.2, height: u * 8.0),
      Radius.circular(u * 3.8),
    );
    canvas.drawRRect(bodyRect, base);

    // Magma Wolf Ears
    for (int dir in [-1, 1]) {
      final earPath = Path()
        ..moveTo(headCenter.dx + dir * u * 1.5, headCenter.dy - u * 2.5)
        ..lineTo(headCenter.dx + dir * u * 3.5, headCenter.dy - u * 6.2)
        ..lineTo(headCenter.dx + dir * u * 4.2, headCenter.dy - u * 1.8)
        ..close();
      canvas.drawPath(earPath, base);

      final innerEar = Path()
        ..moveTo(headCenter.dx + dir * u * 2.0, headCenter.dy - u * 2.5)
        ..lineTo(headCenter.dx + dir * u * 3.2, headCenter.dy - u * 5.2)
        ..lineTo(headCenter.dx + dir * u * 3.6, headCenter.dy - u * 2.2)
        ..close();
      canvas.drawPath(innerEar, flamePaint);
    }

    // Wolf Head
    final headRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: headCenter, width: u * 9.4, height: u * 7.8),
      Radius.circular(u * 3.8),
    );
    canvas.drawRRect(headRect, base);

    // Forehead Magma Rune
    final runePath = Path()
      ..moveTo(headCenter.dx, headCenter.dy - u * 3.0)
      ..lineTo(headCenter.dx + u * 1.0, headCenter.dy - u * 1.6)
      ..lineTo(headCenter.dx, headCenter.dy - u * 0.6)
      ..lineTo(headCenter.dx - u * 1.0, headCenter.dy - u * 1.6)
      ..close();
    canvas.drawPath(runePath, goldFlame);

    // Fierce Amber Eyes
    _paintEye(canvas, Offset(headCenter.dx - u * 1.8, headCenter.dy - u * 0.4), u * 0.75, dark, white, isBlinking, isFierce: true);
    _paintEye(canvas, Offset(headCenter.dx + u * 1.8, headCenter.dy - u * 0.4), u * 0.75, dark, white, isBlinking, isFierce: true);

    // Wolf Snout & Fangs
    final snoutPath = Path()
      ..moveTo(headCenter.dx - u * 1.2, headCenter.dy + u * 0.5)
      ..lineTo(headCenter.dx + u * 1.2, headCenter.dy + u * 0.5)
      ..lineTo(headCenter.dx, headCenter.dy + u * 2.2)
      ..close();
    canvas.drawPath(snoutPath, Paint()..color = const Color(0xFF1C1917));

    // Muscular Wolf Limbs & Flame Paws
    for (int dir in [-1, 1]) {
      // Strong Hind Haunches
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(center.dx + dir * u * 3.8, center.dy + u * 3.2),
          width: u * 3.4,
          height: u * 4.6,
        ),
        base,
      );

      // Forelegs
      final legPath = Path()
        ..moveTo(center.dx + dir * u * 1.8, center.dy + u * 3.5)
        ..lineTo(center.dx + dir * u * 2.2, center.dy + u * 6.0)
        ..lineTo(center.dx + dir * u * 3.4, center.dy + u * 6.0)
        ..lineTo(center.dx + dir * u * 3.0, center.dy + u * 3.5)
        ..close();
      canvas.drawPath(legPath, base);

      // Fiery Paw Pads and Claws
      final pawPath = Path()
        ..moveTo(center.dx + dir * u * 1.6, center.dy + u * 6.0)
        ..lineTo(center.dx + dir * u * 3.6, center.dy + u * 6.0)
        ..lineTo(center.dx + dir * u * 3.2, center.dy + u * 7.0)
        ..lineTo(center.dx + dir * u * 2.0, center.dy + u * 7.0)
        ..close();
      canvas.drawPath(pawPath, flamePaint);
      canvas.drawCircle(Offset(center.dx + dir * u * 2.6, center.dy + u * 6.8), u * 0.4, goldFlame);
    }
  }

  // 7. Phantom Cat: Spectral Wraith Feline (Floating Body, Upward Spirit Tails, Wisps)
  void _paintPhantomCat(Canvas canvas, Offset center, double u, Paint base, Paint sec, Paint white, Paint dark, bool isAdult) {
    final floatY = math.sin(animValue * 2 * math.pi) * u * 0.9;
    final shiftedCenter = Offset(center.dx, center.dy + floatY);
    final headCenter = Offset(shiftedCenter.dx, shiftedCenter.dy - u * 1.8);

    // Twin Ethereal Spirit Tails Curving Upward like Smoke
    for (int dir in [-1, 1]) {
      final tailPath = Path()
        ..moveTo(shiftedCenter.dx + dir * u * 1.5, shiftedCenter.dy + u * 2.5)
        ..cubicTo(
          shiftedCenter.dx + dir * u * 5.5, shiftedCenter.dy + u * 2.0,
          shiftedCenter.dx + dir * u * 6.5, shiftedCenter.dy - u * 2.5,
          shiftedCenter.dx + dir * u * 4.0, shiftedCenter.dy - u * 4.5,
        )
        ..lineTo(shiftedCenter.dx + dir * u * 2.8, shiftedCenter.dy - u * 3.5)
        ..close();
      canvas.drawPath(tailPath, sec..style = PaintingStyle.fill);
    }

    // Ghostly Floating Feline Body
    final bodyPath = Path()
      ..moveTo(shiftedCenter.dx - u * 4.0, shiftedCenter.dy - u * 1.0)
      ..lineTo(shiftedCenter.dx + u * 4.0, shiftedCenter.dy - u * 1.0)
      ..cubicTo(
        shiftedCenter.dx + u * 4.5, shiftedCenter.dy + u * 4.5,
        shiftedCenter.dx - u * 4.5, shiftedCenter.dy + u * 4.5,
        shiftedCenter.dx - u * 4.0, shiftedCenter.dy - u * 1.0,
      );
    canvas.drawPath(bodyPath, base);

    // Spirit Feline Ears
    for (int dir in [-1, 1]) {
      final earPath = Path()
        ..moveTo(headCenter.dx + dir * u * 1.2, headCenter.dy - u * 2.0)
        ..cubicTo(
          headCenter.dx + dir * u * 3.5, headCenter.dy - u * 5.5,
          headCenter.dx + dir * u * 4.5, headCenter.dy - u * 6.5,
          headCenter.dx + dir * u * 2.0, headCenter.dy - u * 5.0,
        )
        ..close();
      canvas.drawPath(earPath, base);
    }

    // Head
    final headRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: headCenter, width: u * 9.2, height: u * 7.5),
      Radius.circular(u * 3.8),
    );
    canvas.drawRRect(headRect, base);

    // Forehead Soul Wisp
    final wisp = Path()
      ..moveTo(headCenter.dx, headCenter.dy - u * 3.2)
      ..quadraticBezierTo(headCenter.dx + u * 1.0, headCenter.dy - u * 1.8, headCenter.dx, headCenter.dy - u * 1.2)
      ..quadraticBezierTo(headCenter.dx - u * 1.0, headCenter.dy - u * 1.8, headCenter.dx, headCenter.dy - u * 3.2);
    canvas.drawPath(wisp, sec);

    // Large Glowing Violet Anime Eyes
    _paintEye(canvas, Offset(headCenter.dx - u * 1.8, headCenter.dy - u * 0.4), u * 0.85, dark, white, isBlinking);
    _paintEye(canvas, Offset(headCenter.dx + u * 1.8, headCenter.dy - u * 0.4), u * 0.85, dark, white, isBlinking);

    // Orbiting Spirit Wisps
    for (int i = 0; i < 3; i++) {
      final orbAngle = (animValue * 2 * math.pi) + (i * 2 * math.pi / 3);
      final orbX = shiftedCenter.dx + math.cos(orbAngle) * u * 5.5;
      final orbY = shiftedCenter.dy + math.sin(orbAngle) * u * 3.0;
      canvas.drawCircle(Offset(orbX, orbY), u * 0.7, sec);
      canvas.drawCircle(Offset(orbX, orbY), u * 0.3, Paint()..color = Colors.white);
    }
  }

  // 8. Forest Fox: Kitsune Flora Guardian (Tall Flame Ears, Forehead Jewel, Leaf Tails)
  void _paintForestFox(Canvas canvas, Offset center, double u, Paint base, Paint sec, Paint white, Paint dark, bool isAdult) {
    final headCenter = Offset(center.dx, center.dy - u * 1.6);

    // Grand Sweeping Kitsune Three-Leaf Tail
    final tailSway = math.sin(animValue * 3 * math.pi) * u * 0.5;
    for (int i = -1; i <= 1; i++) {
      final tailPath = Path()
        ..moveTo(center.dx - u * 2.0, center.dy + u * 2.0)
        ..cubicTo(
          center.dx - u * 5.5, center.dy + u * 1.0 + (i * u * 1.2),
          center.dx - u * 7.5, center.dy - u * 1.5 + (i * u * 1.8) + tailSway,
          center.dx - u * 6.0, center.dy - u * 3.5 + (i * u * 1.5) + tailSway,
        )
        ..close();
      canvas.drawPath(tailPath, base);
      canvas.drawCircle(Offset(center.dx - u * 6.0, center.dy - u * 3.5 + (i * u * 1.5) + tailSway), u * 1.0, sec);
    }

    // Body
    final bodyRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(center.dx, center.dy + u * 1.8), width: u * 8.0, height: u * 7.8),
      Radius.circular(u * 3.8),
    );
    canvas.drawRRect(bodyRect, base);

    // Emerald Leaf Chest Plume
    final chestPlume = Path()
      ..moveTo(center.dx - u * 1.8, center.dy - u * 0.2)
      ..lineTo(center.dx, center.dy + u * 2.5)
      ..lineTo(center.dx + u * 1.8, center.dy - u * 0.2)
      ..close();
    canvas.drawPath(chestPlume, white);

    // Tall Kitsune Flame Ears
    for (int dir in [-1, 1]) {
      final earPath = Path()
        ..moveTo(headCenter.dx + dir * u * 1.5, headCenter.dy - u * 2.5)
        ..lineTo(headCenter.dx + dir * u * 3.2, headCenter.dy - u * 7.0)
        ..lineTo(headCenter.dx + dir * u * 4.5, headCenter.dy - u * 1.8)
        ..close();
      canvas.drawPath(earPath, base);

      final innerEar = Path()
        ..moveTo(headCenter.dx + dir * u * 2.0, headCenter.dy - u * 2.5)
        ..lineTo(headCenter.dx + dir * u * 3.2, headCenter.dy - u * 5.8)
        ..lineTo(headCenter.dx + dir * u * 3.8, headCenter.dy - u * 2.0)
        ..close();
      canvas.drawPath(innerEar, sec);
    }

    // Fox Head
    final headRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: headCenter, width: u * 9.6, height: u * 7.6),
      Radius.circular(u * 3.8),
    );
    canvas.drawRRect(headRect, base);

    // Forehead Nature Leaf Jewel
    final jewelPath = Path()
      ..moveTo(headCenter.dx, headCenter.dy - u * 2.8)
      ..lineTo(headCenter.dx + u * 0.8, headCenter.dy - u * 1.8)
      ..lineTo(headCenter.dx, headCenter.dy - u * 0.8)
      ..lineTo(headCenter.dx - u * 0.8, headCenter.dy - u * 1.8)
      ..close();
    canvas.drawPath(jewelPath, sec);

    // Playful Anime Eyes
    _paintEye(canvas, Offset(headCenter.dx - u * 1.8, headCenter.dy - u * 0.4), u * 0.8, dark, white, isBlinking);
    _paintEye(canvas, Offset(headCenter.dx + u * 1.8, headCenter.dy - u * 0.4), u * 0.8, dark, white, isBlinking);

    // Cute Fox Muzzle
    final snout = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(headCenter.dx, headCenter.dy + u * 1.0), width: u * 2.4, height: u * 1.6), Radius.circular(u * 0.8));
    canvas.drawRRect(snout, white);
    canvas.drawCircle(Offset(headCenter.dx, headCenter.dy + u * 0.6), u * 0.4, dark);

    // Slender Fox Limbs and Forest Paws
    for (int dir in [-1, 1]) {
      // Graceful hind thigh
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(center.dx + dir * u * 3.4, center.dy + u * 3.0),
          width: u * 2.8,
          height: u * 4.2,
        ),
        base,
      );

      // Forelegs with traditional dark kitsune stockings
      final legPath = Path()
        ..moveTo(center.dx + dir * u * 1.6, center.dy + u * 3.6)
        ..lineTo(center.dx + dir * u * 2.0, center.dy + u * 6.2)
        ..lineTo(center.dx + dir * u * 3.0, center.dy + u * 6.2)
        ..lineTo(center.dx + dir * u * 2.6, center.dy + u * 3.6)
        ..close();
      canvas.drawPath(legPath, Paint()..color = const Color(0xFF1E293B));

      // White tipped dainty paws
      final pawRect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(center.dx + dir * u * 2.5, center.dy + u * 6.4),
          width: u * 1.8,
          height: u * 1.2,
        ),
        Radius.circular(u * 0.6),
      );
      canvas.drawRRect(pawRect, white);
    }
  }

  // 9. Iron Bear: Armored Colossus (Stone Pauldrons, Runestone Chestplate, Runic Crest)
  void _paintIronBear(Canvas canvas, Offset center, double u, Paint base, Paint sec, Paint white, Paint dark, bool isAdult) {
    final stonePaint = Paint()..color = const Color(0xFF78716C);
    final goldRune = Paint()..color = const Color(0xFFF59E0B);
    final headCenter = Offset(center.dx, center.dy - u * 2.0);

    // Sturdy Heavy Torso
    final bodyRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(center.dx, center.dy + u * 1.8), width: u * 10.5, height: u * 8.8),
      Radius.circular(u * 4.2),
    );
    canvas.drawRRect(bodyRect, base);

    // Heavy Stone Shoulder Pauldrons
    for (int dir in [-1, 1]) {
      final pauldron = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(center.dx + dir * u * 4.8, center.dy - u * 0.2), width: u * 3.4, height: u * 4.5),
        Radius.circular(u * 1.2),
      );
      canvas.drawRRect(pauldron, stonePaint);
      canvas.drawRRect(pauldron, Paint()..color = goldRune.color..style = PaintingStyle.stroke..strokeWidth = 1.6);
    }

    // Armored Runic Chestplate
    final chestPlate = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(center.dx, center.dy + u * 2.0), width: u * 5.8, height: u * 5.0),
      Radius.circular(u * 1.4),
    );
    canvas.drawRRect(chestPlate, stonePaint);

    // Glowing Center Rune Emblem
    canvas.drawCircle(Offset(center.dx, center.dy + u * 2.0), u * 1.2, goldRune);
    canvas.drawCircle(Offset(center.dx, center.dy + u * 2.0), u * 0.6, Paint()..color = Colors.white);

    // Armored Head with Runic Brow
    final headRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: headCenter, width: u * 10.0, height: u * 8.2),
      Radius.circular(u * 4.0),
    );
    canvas.drawRRect(headRect, base);

    // Armored Brow Plate
    final browPlate = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(headCenter.dx, headCenter.dy - u * 2.2), width: u * 6.5, height: u * 1.6),
      Radius.circular(u * 0.8),
    );
    canvas.drawRRect(browPlate, stonePaint);

    // Resolute Anime Eyes
    _paintEye(canvas, Offset(headCenter.dx - u * 2.0, headCenter.dy - u * 0.6), u * 0.75, dark, white, isBlinking);
    _paintEye(canvas, Offset(headCenter.dx + u * 2.0, headCenter.dy - u * 0.6), u * 0.75, dark, white, isBlinking);

    // Heavy Armored Colossus Limbs & Bear Paws
    for (int dir in [-1, 1]) {
      // Massive bear shoulder & thigh plates
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(center.dx + dir * u * 4.4, center.dy + u * 3.5),
          width: u * 3.6,
          height: u * 4.8,
        ),
        base,
      );

      // Heavy forearm pillars
      final foreleg = Path()
        ..moveTo(center.dx + dir * u * 1.8, center.dy + u * 3.5)
        ..lineTo(center.dx + dir * u * 1.6, center.dy + u * 6.2)
        ..lineTo(center.dx + dir * u * 3.8, center.dy + u * 6.2)
        ..lineTo(center.dx + dir * u * 3.4, center.dy + u * 3.5)
        ..close();
      canvas.drawPath(foreleg, base);

      // Armored Stone Paws with Runestone Claws
      final pawRect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(center.dx + dir * u * 2.7, center.dy + u * 6.5),
          width: u * 3.2,
          height: u * 2.0,
        ),
        Radius.circular(u * 0.9),
      );
      canvas.drawRRect(pawRect, stonePaint);
      canvas.drawRRect(pawRect, Paint()..color = goldRune.color..style = PaintingStyle.stroke..strokeWidth = 1.4);

      // Claws
      for (int c = -1; c <= 1; c++) {
        canvas.drawCircle(Offset(center.dx + dir * u * 2.7 + (c * u * 0.8), center.dy + u * 7.3), u * 0.35, goldRune);
      }
    }
  }

  // 10. Snow Leopard: Crystalline Frost Stalker (Ice Spikes, Frost Mask, Blizzard Tail)
  void _paintSnowLeopard(Canvas canvas, Offset center, double u, Paint base, Paint sec, Paint white, Paint dark, bool isAdult) {
    final icePaint = Paint()..color = const Color(0xFF7DD3FC);
    final headCenter = Offset(center.dx, center.dy - u * 1.8);

    // Massive Swirling Blizzard Frost Tail with Ice Shards
    final tailPath = Path()
      ..moveTo(center.dx - u * 2.5, center.dy + u * 2.5)
      ..cubicTo(
        center.dx - u * 7.5, center.dy + u * 1.5,
        center.dx - u * 8.5, center.dy - u * 2.5,
        center.dx - u * 6.2, center.dy - u * 4.5,
      )
      ..close();
    canvas.drawPath(tailPath, base);
    canvas.drawCircle(Offset(center.dx - u * 6.2, center.dy - u * 4.5), u * 1.4, icePaint);

    // Ice Spikes along Spine
    for (int i = 0; i < 3; i++) {
      final spike = Path()
        ..moveTo(center.dx - u * 1.0, center.dy - u * 0.5 + (i * u * 1.6))
        ..lineTo(center.dx - u * 2.5, center.dy - u * 1.2 + (i * u * 1.6))
        ..lineTo(center.dx - u * 1.0, center.dy - u * 1.8 + (i * u * 1.6))
        ..close();
      canvas.drawPath(spike, icePaint);
    }

    // Feline Torso
    final bodyRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(center.dx, center.dy + u * 1.8), width: u * 8.8, height: u * 8.2),
      Radius.circular(u * 4.0),
    );
    canvas.drawRRect(bodyRect, base);

    // Frost Diamond on Chest
    final chestDiamond = Path()
      ..moveTo(center.dx, center.dy + u * 0.5)
      ..lineTo(center.dx + u * 1.6, center.dy + u * 2.0)
      ..lineTo(center.dx, center.dy + u * 3.5)
      ..lineTo(center.dx - u * 1.6, center.dy + u * 2.0)
      ..close();
    canvas.drawPath(chestDiamond, icePaint);

    // Frost Crystal Horns on Brow
    for (int dir in [-1, 1]) {
      final horn = Path()
        ..moveTo(headCenter.dx + dir * u * 1.8, headCenter.dy - u * 2.5)
        ..lineTo(headCenter.dx + dir * u * 3.2, headCenter.dy - u * 6.0)
        ..lineTo(headCenter.dx + dir * u * 3.8, headCenter.dy - u * 2.0)
        ..close();
      canvas.drawPath(horn, icePaint);
    }

    // Head
    final headRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: headCenter, width: u * 9.8, height: u * 8.0),
      Radius.circular(u * 4.0),
    );
    canvas.drawRRect(headRect, base);

    // Piercing Icy Eyes
    _paintEye(canvas, Offset(headCenter.dx - u * 1.8, headCenter.dy - u * 0.4), u * 0.8, dark, white, isBlinking, isFierce: true);
    _paintEye(canvas, Offset(headCenter.dx + u * 1.8, headCenter.dy - u * 0.4), u * 0.8, dark, white, isBlinking, isFierce: true);

    // Powerful Frost Stalker Limbs & Claws
    for (int dir in [-1, 1]) {
      // Muscular hind thigh with rosette spot
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(center.dx + dir * u * 3.8, center.dy + u * 3.4),
          width: u * 3.2,
          height: u * 4.4,
        ),
        base,
      );
      canvas.drawCircle(Offset(center.dx + dir * u * 3.8, center.dy + u * 3.4), u * 0.7, sec);

      // Forelegs
      final legPath = Path()
        ..moveTo(center.dx + dir * u * 1.8, center.dy + u * 3.6)
        ..lineTo(center.dx + dir * u * 2.2, center.dy + u * 6.2)
        ..lineTo(center.dx + dir * u * 3.4, center.dy + u * 6.2)
        ..lineTo(center.dx + dir * u * 2.8, center.dy + u * 3.6)
        ..close();
      canvas.drawPath(legPath, base);

      // Padded Frost Paws with Icy Claws
      final pawRect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(center.dx + dir * u * 2.8, center.dy + u * 6.4),
          width: u * 2.4,
          height: u * 1.6,
        ),
        Radius.circular(u * 0.8),
      );
      canvas.drawRRect(pawRect, white);
      // Ice Claws
      for (int c = -1; c <= 1; c++) {
        canvas.drawCircle(Offset(center.dx + dir * u * 2.8 + (c * u * 0.6), center.dy + u * 7.1), u * 0.3, icePaint);
      }
    }
  }

  // 11. Red Panda: Tribal Runic Familiar (Flame-Tipped Ears, Bandit Mask Flames, Ring Energy Tail)
  void _paintRedPanda(Canvas canvas, Offset center, double u, Paint base, Paint sec, Paint white, Paint dark, bool isAdult) {
    final headCenter = Offset(center.dx, center.dy - u * 1.8);

    // Thick Fluffy Banded Energy Tail
    final tailCenter = Offset(center.dx - u * 4.6, center.dy + u * 1.5);
    final tailRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: tailCenter, width: u * 4.5, height: u * 7.5),
      Radius.circular(u * 2.2),
    );
    canvas.drawRRect(tailRect, base);

    // Tail Energy Rings
    for (int i = -1; i <= 1; i++) {
      canvas.drawRect(
        Rect.fromLTWH(tailCenter.dx - u * 2.2, tailCenter.dy + (i * u * 1.8), u * 4.4, u * 0.9),
        sec,
      );
    }

    // Torso
    final bodyRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(center.dx, center.dy + u * 1.8), width: u * 8.6, height: u * 8.2),
      Radius.circular(u * 4.0),
    );
    canvas.drawRRect(bodyRect, base);

    // Chest Plume
    final bellyRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(center.dx, center.dy + u * 2.2), width: u * 4.6, height: u * 4.6),
      Radius.circular(u * 2.3),
    );
    canvas.drawRRect(bellyRect, white);

    // Flame-Tipped Ears
    for (int dir in [-1, 1]) {
      final earPath = Path()
        ..moveTo(headCenter.dx + dir * u * 1.5, headCenter.dy - u * 2.5)
        ..lineTo(headCenter.dx + dir * u * 3.8, headCenter.dy - u * 6.5)
        ..lineTo(headCenter.dx + dir * u * 4.2, headCenter.dy - u * 1.8)
        ..close();
      canvas.drawPath(earPath, base);

      final flameTip = Path()
        ..moveTo(headCenter.dx + dir * u * 2.6, headCenter.dy - u * 4.5)
        ..lineTo(headCenter.dx + dir * u * 3.8, headCenter.dy - u * 6.5)
        ..lineTo(headCenter.dx + dir * u * 3.8, headCenter.dy - u * 4.0)
        ..close();
      canvas.drawPath(flameTip, sec);
    }

    // Head
    final headRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: headCenter, width: u * 10.4, height: u * 8.2),
      Radius.circular(u * 4.2),
    );
    canvas.drawRRect(headRect, base);

    // Tribal Bandit Mask Eye Flames
    for (int dir in [-1, 1]) {
      final maskPath = Path()
        ..moveTo(headCenter.dx + dir * u * 1.0, headCenter.dy - u * 1.8)
        ..lineTo(headCenter.dx + dir * u * 3.8, headCenter.dy - u * 1.0)
        ..lineTo(headCenter.dx + dir * u * 4.8, headCenter.dy + u * 0.2)
        ..lineTo(headCenter.dx + dir * u * 3.2, headCenter.dy + u * 1.0)
        ..close();
      canvas.drawPath(maskPath, white);
    }

    // Expressive Pokemon Creature Eyes
    _paintEye(canvas, Offset(headCenter.dx - u * 2.0, headCenter.dy - u * 0.4), u * 0.8, dark, white, isBlinking);
    _paintEye(canvas, Offset(headCenter.dx + u * 2.0, headCenter.dy - u * 0.4), u * 0.8, dark, white, isBlinking);

    // Muzzle & Forehead Rune
    final muzzle = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(headCenter.dx, headCenter.dy + u * 1.0), width: u * 2.6, height: u * 1.8), Radius.circular(u * 0.9));
    canvas.drawRRect(muzzle, white);
    canvas.drawCircle(Offset(headCenter.dx, headCenter.dy + u * 0.6), u * 0.4, dark);

    // Sturdy Rounded Limbs & Paws
    for (int dir in [-1, 1]) {
      // Fluffy hind thigh
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(center.dx + dir * u * 3.6, center.dy + u * 3.2),
          width: u * 3.2,
          height: u * 4.2,
        ),
        base,
      );

      // Dark forelegs
      final legPath = Path()
        ..moveTo(center.dx + dir * u * 1.6, center.dy + u * 3.6)
        ..lineTo(center.dx + dir * u * 2.0, center.dy + u * 6.2)
        ..lineTo(center.dx + dir * u * 3.2, center.dy + u * 6.2)
        ..lineTo(center.dx + dir * u * 2.8, center.dy + u * 3.6)
        ..close();
      canvas.drawPath(legPath, Paint()..color = const Color(0xFF292524));

      // Cute Rounded Paws
      final pawRect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(center.dx + dir * u * 2.6, center.dy + u * 6.4),
          width: u * 2.2,
          height: u * 1.6,
        ),
        Radius.circular(u * 0.8),
      );
      canvas.drawRRect(pawRect, Paint()..color = const Color(0xFF1C1917));
      // Paw Toe beans
      canvas.drawCircle(Offset(center.dx + dir * u * 2.6, center.dy + u * 6.4), u * 0.45, sec);
    }
  }

  void _paintAscended(Canvas canvas, Size size, Offset center, double unit) {
    final auraPulsePaint = Paint()
      ..color = species.baseColor.withValues(alpha: 0.15)
      ..style = PaintingStyle.stroke
      ..strokeWidth = unit * 0.5
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    final pulseScale = 1.0 + math.sin(animValue * math.pi) * 0.2;
    canvas.drawCircle(center, unit * 11.0 * pulseScale, auraPulsePaint);

    final auraPaint = Paint()
      ..color = species.baseColor.withValues(alpha: 0.3)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 20);
    canvas.drawCircle(center, unit * 9.0, auraPaint);

    final haloCenter = Offset(
        center.dx, center.dy - (unit * 6.5) + (math.sin(animValue * 2 * math.pi) * 2));
    final haloPaint = Paint()
      ..color = const Color(0xFFFDE047)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..maskFilter = const MaskFilter.blur(BlurStyle.solid, 2);

    canvas.drawOval(
      Rect.fromCenter(
          center: haloCenter, width: unit * 5.5, height: unit * 1.8),
      haloPaint,
    );

    final orbitAngle = animValue * 2 * math.pi;
    final orb1 = Offset(
        center.dx + (math.cos(orbitAngle) * unit * 6.5),
        center.dy + (math.sin(orbitAngle) * unit * 3.5));
    final orb2 = Offset(
        center.dx + (math.cos(orbitAngle + math.pi) * unit * 6.5),
        center.dy + (math.sin(orbitAngle + math.pi) * unit * 3.5));

    final orbPaint = Paint()
      ..color = const Color(0xFF38BDF8)
      ..style = PaintingStyle.fill;

    for (int i = 1; i <= 3; i++) {
      final tailPaint = Paint()
        ..color = const Color(0xFF38BDF8).withValues(alpha: 1.0 - i * 0.25)
        ..style = PaintingStyle.fill;
      final tail1 = Offset(
          center.dx + (math.cos(orbitAngle - i * 0.2) * unit * 6.5),
          center.dy + (math.sin(orbitAngle - i * 0.2) * unit * 3.5));
      final tail2 = Offset(
          center.dx + (math.cos(orbitAngle + math.pi - i * 0.2) * unit * 6.5),
          center.dy + (math.sin(orbitAngle + math.pi - i * 0.2) * unit * 3.5));
      canvas.drawCircle(tail1, unit * (0.6 - i * 0.15), tailPaint);
      canvas.drawCircle(tail2, unit * (0.6 - i * 0.15), tailPaint);
    }

    canvas.drawCircle(orb1, unit * 0.6, orbPaint);
    canvas.drawCircle(orb2, unit * 0.6, orbPaint);

    _paintCreature(canvas, size, center, unit, scale: 1.0, isAdult: true);
  }

  void _paintEvolutionAura(
      Canvas canvas, Size size, Offset center, double unit) {
    final sparklePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.85)
      ..style = PaintingStyle.fill;

    const sparkleCount = 8;
    for (int i = 0; i < sparkleCount; i++) {
      final angle = (i * (2 * math.pi / sparkleCount)) + (animValue * math.pi);
      final radius = (unit * 6.0) +
          (math.sin(animValue * 4 * math.pi + i) * unit * 1.5);
      final spX = center.dx + (math.cos(angle) * radius);
      final spY = center.dy + (math.sin(angle) * radius);

      final starPath = Path()
        ..moveTo(spX, spY - (unit * 0.6))
        ..lineTo(spX + (unit * 0.3), spY)
        ..lineTo(spX, spY + (unit * 0.6))
        ..lineTo(spX - (unit * 0.3), spY)
        ..close();
      canvas.drawPath(starPath, sparklePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _PetPainter oldDelegate) {
    return oldDelegate.species != species ||
        oldDelegate.stage != stage ||
        oldDelegate.xpProgress != xpProgress ||
        oldDelegate.breathOffset != breathOffset ||
        oldDelegate.animValue != animValue ||
        oldDelegate.isBlinking != isBlinking ||
        oldDelegate.isFeeding != isFeeding ||
        oldDelegate.isEvolving != isEvolving;
  }
}

class PetFaceAvatar extends StatelessWidget {
  final PetSpecies species;
  final double size;

  const PetFaceAvatar({
    super.key,
    required this.species,
    this.size = 44,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size / 2),
        child: OverflowBox(
          minWidth: size * 2.2,
          maxWidth: size * 2.2,
          minHeight: size * 2.2,
          maxHeight: size * 2.2,
          alignment: const Alignment(0.0, -0.45),
          child: PetCanvas(
            pet: Pet(
              id: 'face_${species.id}',
              name: species.name,
              species: species,
              level: 15,
            ),
            size: size * 2.2,
          ),
        ),
      ),
    );
  }
}

