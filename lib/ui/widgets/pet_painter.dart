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
    final lit = highlightColor ?? Color.lerp(baseColor, Colors.white, 0.32)!;
    final shadow =
        shadowColor ?? Color.lerp(baseColor, const Color(0xFF020617), 0.45)!;
    return Paint()
      ..shader = RadialGradient(
        center: focalPoint,
        radius: 0.95,
        colors: [lit, baseColor, shadow],
        stops: const [0.0, 0.52, 1.0],
      ).createShader(bounds);
  }

  Path _buildOrganicHead(
    Offset c,
    double w,
    double h, {
    double cheekWidth = 1.14,
  }) {
    final path = Path();
    path.moveTo(c.dx - w * 0.36, c.dy - h * 0.40);
    path.cubicTo(
      c.dx - w * 0.18,
      c.dy - h * 0.52,
      c.dx + w * 0.18,
      c.dy - h * 0.52,
      c.dx + w * 0.36,
      c.dy - h * 0.40,
    );
    path.cubicTo(
      c.dx + w * 0.48,
      c.dy - h * 0.18,
      c.dx + w * (0.50 * cheekWidth),
      c.dy + h * 0.12,
      c.dx + w * 0.38,
      c.dy + h * 0.38,
    );
    path.cubicTo(
      c.dx + w * 0.20,
      c.dy + h * 0.52,
      c.dx - w * 0.20,
      c.dy + h * 0.52,
      c.dx - w * 0.38,
      c.dy + h * 0.38,
    );
    path.cubicTo(
      c.dx - w * (0.50 * cheekWidth),
      c.dy + h * 0.12,
      c.dx - w * 0.48,
      c.dy - h * 0.18,
      c.dx - w * 0.36,
      c.dy - h * 0.40,
    );
    path.close();
    return path;
  }

  Path _buildOrganicTorso(
    Offset c,
    double w,
    double h, {
    double shoulderSpread = 1.0,
    double haunchSpread = 1.08,
  }) {
    final path = Path();
    path.moveTo(c.dx - w * 0.32 * shoulderSpread, c.dy - h * 0.46);
    path.cubicTo(
      c.dx - w * 0.14,
      c.dy - h * 0.50,
      c.dx + w * 0.14,
      c.dy - h * 0.50,
      c.dx + w * 0.32 * shoulderSpread,
      c.dy - h * 0.46,
    );
    path.cubicTo(
      c.dx + w * 0.46,
      c.dy - h * 0.12,
      c.dx + w * 0.50 * haunchSpread,
      c.dy + h * 0.22,
      c.dx + w * 0.36,
      c.dy + h * 0.48,
    );
    path.cubicTo(
      c.dx + w * 0.18,
      c.dy + h * 0.52,
      c.dx - w * 0.18,
      c.dy + h * 0.52,
      c.dx - w * 0.36,
      c.dy + h * 0.48,
    );
    path.cubicTo(
      c.dx - w * 0.50 * haunchSpread,
      c.dy + h * 0.22,
      c.dx - w * 0.46,
      c.dy - h * 0.12,
      c.dx - w * 0.32 * shoulderSpread,
      c.dy - h * 0.46,
    );
    path.close();
    return path;
  }

  void _paintRealisticMuzzle(
    Canvas canvas,
    Offset muzzleCenter,
    double w,
    double h,
    Color muzzleColor, {
    Color? noseColor,
  }) {
    final muzzleBounds = Rect.fromCenter(
      center: muzzleCenter,
      width: w,
      height: h,
    );
    final muzzlePaint = _volumetricPaint(
      muzzleBounds,
      muzzleColor,
      focalPoint: const Alignment(0.0, -0.3),
    );

    final muzzlePath = Path();
    muzzlePath.moveTo(muzzleCenter.dx - w * 0.45, muzzleCenter.dy - h * 0.1);
    muzzlePath.cubicTo(
      muzzleCenter.dx - w * 0.38,
      muzzleCenter.dy - h * 0.48,
      muzzleCenter.dx + w * 0.38,
      muzzleCenter.dy - h * 0.48,
      muzzleCenter.dx + w * 0.45,
      muzzleCenter.dy - h * 0.1,
    );
    muzzlePath.cubicTo(
      muzzleCenter.dx + w * 0.48,
      muzzleCenter.dy + h * 0.45,
      muzzleCenter.dx - w * 0.48,
      muzzleCenter.dy + h * 0.45,
      muzzleCenter.dx - w * 0.45,
      muzzleCenter.dy - h * 0.1,
    );
    muzzlePath.close();
    canvas.drawPath(muzzlePath, muzzlePaint);

    final nColor = noseColor ?? const Color(0xFF1E293B);
    final noseCenter = Offset(muzzleCenter.dx, muzzleCenter.dy - h * 0.15);
    final noseWidth = w * 0.42;
    final noseHeight = h * 0.36;

    final nosePath = Path()
      ..moveTo(
        noseCenter.dx - noseWidth * 0.5,
        noseCenter.dy - noseHeight * 0.25,
      )
      ..quadraticBezierTo(
        noseCenter.dx,
        noseCenter.dy - noseHeight * 0.55,
        noseCenter.dx + noseWidth * 0.5,
        noseCenter.dy - noseHeight * 0.25,
      )
      ..quadraticBezierTo(
        noseCenter.dx + noseWidth * 0.42,
        noseCenter.dy + noseHeight * 0.5,
        noseCenter.dx,
        noseCenter.dy + noseHeight * 0.58,
      )
      ..quadraticBezierTo(
        noseCenter.dx - noseWidth * 0.42,
        noseCenter.dy + noseHeight * 0.5,
        noseCenter.dx - noseWidth * 0.5,
        noseCenter.dy - noseHeight * 0.25,
      )
      ..close();
    canvas.drawPath(nosePath, Paint()..color = nColor);

    final nostrilPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.75)
      ..style = PaintingStyle.fill;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(
          noseCenter.dx - noseWidth * 0.22,
          noseCenter.dy + noseHeight * 0.08,
        ),
        width: noseWidth * 0.22,
        height: noseHeight * 0.30,
      ),
      nostrilPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(
          noseCenter.dx + noseWidth * 0.22,
          noseCenter.dy + noseHeight * 0.08,
        ),
        width: noseWidth * 0.22,
        height: noseHeight * 0.30,
      ),
      nostrilPaint,
    );

    canvas.drawCircle(
      Offset(
        noseCenter.dx - noseWidth * 0.15,
        noseCenter.dy - noseHeight * 0.18,
      ),
      noseWidth * 0.12,
      Paint()..color = Colors.white.withValues(alpha: 0.75),
    );

    final mouthPaint = Paint()
      ..color = nColor.withValues(alpha: 0.65)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final philtrumY = noseCenter.dy + noseHeight * 0.58;
    canvas.drawLine(
      Offset(noseCenter.dx, philtrumY),
      Offset(noseCenter.dx, philtrumY + h * 0.20),
      mouthPaint,
    );
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(noseCenter.dx - w * 0.14, philtrumY + h * 0.20),
        width: w * 0.24,
        height: h * 0.18,
      ),
      0.1,
      2.6,
      false,
      mouthPaint,
    );
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(noseCenter.dx + w * 0.14, philtrumY + h * 0.20),
        width: w * 0.24,
        height: h * 0.18,
      ),
      0.4,
      2.6,
      false,
      mouthPaint,
    );
  }

  void _paintRealisticEar(
    Canvas canvas,
    Offset basePos,
    Offset tipPos,
    double baseWidth,
    Color outerColor,
    Color innerColor, {
    bool rounded = false,
  }) {
    final bounds = Rect.fromPoints(
      basePos - Offset(baseWidth, baseWidth),
      tipPos + Offset(baseWidth, baseWidth),
    );
    final outerPaint = _volumetricPaint(bounds, outerColor);
    final earPath = Path();
    earPath.moveTo(basePos.dx - baseWidth * 0.5, basePos.dy);
    if (rounded) {
      earPath.cubicTo(
        basePos.dx - baseWidth * 0.6,
        tipPos.dy + (basePos.dy - tipPos.dy) * 0.35,
        tipPos.dx - baseWidth * 0.35,
        tipPos.dy,
        tipPos.dx,
        tipPos.dy,
      );
      earPath.cubicTo(
        tipPos.dx + baseWidth * 0.35,
        tipPos.dy,
        basePos.dx + baseWidth * 0.6,
        tipPos.dy + (basePos.dy - tipPos.dy) * 0.35,
        basePos.dx + baseWidth * 0.5,
        basePos.dy,
      );
    } else {
      earPath.cubicTo(
        basePos.dx - baseWidth * 0.35,
        tipPos.dy + (basePos.dy - tipPos.dy) * 0.45,
        tipPos.dx - baseWidth * 0.18,
        tipPos.dy,
        tipPos.dx,
        tipPos.dy,
      );
      earPath.cubicTo(
        tipPos.dx + baseWidth * 0.18,
        tipPos.dy,
        basePos.dx + baseWidth * 0.35,
        tipPos.dy + (basePos.dy - tipPos.dy) * 0.45,
        basePos.dx + baseWidth * 0.5,
        basePos.dy,
      );
    }
    earPath.close();
    canvas.drawPath(earPath, outerPaint);

    final innerBounds = Rect.fromPoints(basePos, tipPos);
    final innerPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          innerColor.withValues(alpha: 0.88),
          Color.lerp(innerColor, const Color(0xFF0F172A), 0.45)!,
        ],
      ).createShader(innerBounds);

    final innerPath = Path();
    innerPath.moveTo(basePos.dx - baseWidth * 0.22, basePos.dy - 2);
    innerPath.cubicTo(
      basePos.dx - baseWidth * 0.18,
      tipPos.dy + (basePos.dy - tipPos.dy) * 0.45,
      tipPos.dx - baseWidth * 0.1,
      tipPos.dy + (basePos.dy - tipPos.dy) * 0.2,
      tipPos.dx,
      tipPos.dy + (basePos.dy - tipPos.dy) * 0.2,
    );
    innerPath.cubicTo(
      tipPos.dx + baseWidth * 0.1,
      tipPos.dy + (basePos.dy - tipPos.dy) * 0.2,
      basePos.dx + baseWidth * 0.18,
      tipPos.dy + (basePos.dy - tipPos.dy) * 0.45,
      basePos.dx + baseWidth * 0.22,
      basePos.dy - 2,
    );
    innerPath.close();
    canvas.drawPath(innerPath, innerPaint);
  }

  void _paintRealisticPaw(
    Canvas canvas,
    Offset pawCenter,
    double width,
    double height,
    Color pawColor, {
    bool showClaws = false,
    Color? clawColor,
  }) {
    final pawBounds = Rect.fromCenter(
      center: pawCenter,
      width: width,
      height: height,
    );
    final pawPaint = _volumetricPaint(
      pawBounds,
      pawColor,
      focalPoint: const Alignment(-0.15, -0.35),
    );

    final pawPath = Path();
    pawPath.moveTo(pawCenter.dx - width * 0.44, pawCenter.dy - height * 0.28);
    pawPath.cubicTo(
      pawCenter.dx - width * 0.46,
      pawCenter.dy + height * 0.25,
      pawCenter.dx - width * 0.24,
      pawCenter.dy + height * 0.52,
      pawCenter.dx - width * 0.18,
      pawCenter.dy + height * 0.52,
    );
    pawPath.cubicTo(
      pawCenter.dx - width * 0.08,
      pawCenter.dy + height * 0.60,
      pawCenter.dx + width * 0.08,
      pawCenter.dy + height * 0.60,
      pawCenter.dx + width * 0.18,
      pawCenter.dy + height * 0.52,
    );
    pawPath.cubicTo(
      pawCenter.dx + width * 0.24,
      pawCenter.dy + height * 0.52,
      pawCenter.dx + width * 0.46,
      pawCenter.dy + height * 0.25,
      pawCenter.dx + width * 0.44,
      pawCenter.dy - height * 0.28,
    );
    pawPath.close();
    canvas.drawPath(pawPath, pawPaint);

    final creasePaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.22)
      ..strokeWidth = 0.9
      ..style = PaintingStyle.stroke;
    canvas.drawLine(
      Offset(pawCenter.dx - width * 0.11, pawCenter.dy + height * 0.18),
      Offset(pawCenter.dx - width * 0.11, pawCenter.dy + height * 0.52),
      creasePaint,
    );
    canvas.drawLine(
      Offset(pawCenter.dx + width * 0.11, pawCenter.dy + height * 0.18),
      Offset(pawCenter.dx + width * 0.11, pawCenter.dy + height * 0.52),
      creasePaint,
    );

    if (showClaws) {
      final cPaint = Paint()
        ..color = clawColor ?? const Color(0xFF0F172A)
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round;
      for (double offset in [-0.20, 0.0, 0.20]) {
        canvas.drawLine(
          Offset(pawCenter.dx + width * offset, pawCenter.dy + height * 0.45),
          Offset(pawCenter.dx + width * offset, pawCenter.dy + height * 0.68),
          cPaint,
        );
      }
    }
  }

  void _paintEye(
    Canvas canvas,
    Offset eye,
    double eyeUnit,
    Paint darkPaint,
    Paint whitePaint,
    bool isBlinking, {
    bool isFierce = false,
    bool isBaby = false,
  }) {
    if (isBlinking) {
      final blinkPaint = Paint()
        ..color = const Color(0xFF16241C)
        ..strokeWidth = eyeUnit * (isBaby ? 1.05 : 0.9)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;
      // Gentle downward curved happy-eye arc (⌒) centered at the exact same Y coordinate as open eyes
      final arcPath = Path()
        ..moveTo(eye.dx - eyeUnit * 1.3, eye.dy + eyeUnit * 0.3)
        ..quadraticBezierTo(
          eye.dx,
          eye.dy - eyeUnit * 0.65,
          eye.dx + eyeUnit * 1.3,
          eye.dy + eyeUnit * 0.3,
        );
      canvas.drawPath(arcPath, blinkPaint);
    } else {
      final eyeWidth = eyeUnit * (isBaby ? 2.6 : (isFierce ? 2.0 : 2.2));
      final eyeHeight = eyeUnit * (isBaby ? 3.0 : (isFierce ? 2.3 : 2.6));
      final eyeRect = Rect.fromCenter(
        center: eye,
        width: eyeWidth,
        height: eyeHeight,
      );

      // Sclera with natural gentle curvature
      canvas.drawOval(eyeRect, whitePaint);

      // Dark eyelid contour / natural liner
      final lidPaint = Paint()
        ..color = const Color(0xFF0F172A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = eyeUnit * 0.42;
      canvas.drawOval(eyeRect, lidPaint);

      // Limbal ring & deep multi-layered iris
      final irisWidth = eyeWidth * 0.82;
      final irisHeight = eyeHeight * 0.85;
      final irisRect = Rect.fromCenter(
        center: eye,
        width: irisWidth,
        height: irisHeight,
      );
      final irisShader = RadialGradient(
        center: const Alignment(-0.2, -0.3),
        radius: 0.9,
        colors: [
          Color.lerp(species.secondaryColor, Colors.white, 0.4)!,
          species.secondaryColor,
          Color.lerp(species.secondaryColor, const Color(0xFF020617), 0.6)!,
        ],
        stops: const [0.0, 0.5, 1.0],
      ).createShader(irisRect);
      canvas.drawOval(irisRect, Paint()..shader = irisShader);

      // Center deep black pupil
      final pupilWidth = irisWidth * (isBaby ? 0.54 : 0.44);
      final pupilHeight = irisHeight * (isBaby ? 0.66 : 0.60);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(eye.dx, eye.dy + eyeUnit * 0.05),
          width: pupilWidth,
          height: pupilHeight,
        ),
        Paint()..color = const Color(0xFF050811),
      );

      // Upper lid shadow across the top of the eye
      final shadowPath = Path()
        ..moveTo(eye.dx - eyeWidth * 0.45, eye.dy - eyeHeight * 0.1)
        ..cubicTo(
          eye.dx - eyeWidth * 0.2,
          eye.dy - eyeHeight * 0.5,
          eye.dx + eyeWidth * 0.2,
          eye.dy - eyeHeight * 0.5,
          eye.dx + eyeWidth * 0.45,
          eye.dy - eyeHeight * 0.1,
        )
        ..cubicTo(
          eye.dx + eyeWidth * 0.2,
          eye.dy - eyeHeight * 0.2,
          eye.dx - eyeWidth * 0.2,
          eye.dy - eyeHeight * 0.2,
          eye.dx - eyeWidth * 0.45,
          eye.dy - eyeHeight * 0.1,
        )
        ..close();
      canvas.drawPath(
        shadowPath,
        Paint()..color = Colors.black.withValues(alpha: 0.35),
      );

      // Specular sunlight gleams
      final gleamPaint = Paint()..color = Colors.white;
      canvas.drawCircle(
        Offset(eye.dx - eyeUnit * 0.38, eye.dy - eyeUnit * 0.45),
        eyeUnit * 0.40,
        gleamPaint,
      );
      canvas.drawCircle(
        Offset(eye.dx + eyeUnit * 0.32, eye.dy + eyeUnit * 0.35),
        eyeUnit * 0.22,
        gleamPaint,
      );
    }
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
        Offset(
          center.dx + (i * unit * 1.3) - 8,
          nestY + (math.sin(i * 1.2) * 3),
        ),
        Offset(
          center.dx + (i * unit * 1.3) + 8,
          nestY - (math.cos(i * 1.2) * 3),
        ),
        nestPaint,
      );
    }

    // Woodland moss sprigs interwoven in nest
    final mossPaint = Paint()
      ..color = const Color(0xFF2D6A4F)
      ..style = PaintingStyle.fill;
    for (int i = -3; i <= 3; i += 2) {
      canvas.drawCircle(
        Offset(center.dx + (i * unit * 1.3) + 2, nestY + 2),
        3.5,
        mossPaint,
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
    canvas.drawPath(eggPath, eggPaint);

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

  void _paintCrystallineEgg(
    Canvas canvas,
    Size size,
    Offset center,
    double unit,
  ) {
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
        eggCenter.dy + (unit * 4.0),
      )
      ..cubicTo(
        eggCenter.dx - (unit * 6.0),
        eggCenter.dy + (unit * 4.0),
        eggCenter.dx - (unit * 6.5),
        eggCenter.dy - (unit * 5.0),
        eggCenter.dx,
        eggCenter.dy - (unit * 5.5),
      )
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

    _paintCrack(canvas, eggCenter, unit, Colors.white, const Color(0xFF7DD3FC));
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

  void _paintHatchling(Canvas canvas, Size size, Offset center, double unit) {
    final hatchUnit = unit * 0.82;
    final basePaint = Paint()..color = species.baseColor;
    final secondaryPaint = Paint()..color = species.secondaryColor;
    final whitePaint = Paint()..color = const Color(0xFFF8FAFC);
    final darkPaint = Paint()..color = const Color(0xFF0F172A);

    final nestPaint = Paint()
      ..color = const Color(0xFF854D0E).withValues(alpha: 0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round;

    final nestY = size.height - (unit * 2.2);
    for (int i = -3; i <= 3; i++) {
      canvas.drawLine(
        Offset(
          center.dx + (i * unit * 1.3) - 8,
          nestY + (math.sin(i * 1.2) * 3),
        ),
        Offset(
          center.dx + (i * unit * 1.3) + 8,
          nestY - (math.cos(i * 1.2) * 3),
        ),
        nestPaint,
      );
    }

    // Woodland moss sprigs interwoven in nest
    final mossPaint = Paint()
      ..color = const Color(0xFF2D6A4F)
      ..style = PaintingStyle.fill;
    for (int i = -3; i <= 3; i += 2) {
      canvas.drawCircle(
        Offset(center.dx + (i * unit * 1.3) + 2, nestY + 2),
        3.5,
        mossPaint,
      );
    }

    final peekBob = math.sin(animValue * 2 * math.pi) * 2.5;
    final headCenter = Offset(
      center.dx,
      center.dy - (hatchUnit * 1.5) + peekBob,
    );

    // Species-specific head appendages for hatchling
    switch (species) {
      case PetSpecies.stormEagle:
        // Golden lightning feather tuft
        final crestPath = Path()
          ..moveTo(
            headCenter.dx - hatchUnit * 1.5,
            headCenter.dy - hatchUnit * 3.8,
          )
          ..lineTo(
            headCenter.dx - hatchUnit * 2.2,
            headCenter.dy - hatchUnit * 5.8,
          )
          ..lineTo(headCenter.dx, headCenter.dy - hatchUnit * 4.2)
          ..lineTo(
            headCenter.dx + hatchUnit * 2.2,
            headCenter.dy - hatchUnit * 5.8,
          )
          ..lineTo(
            headCenter.dx + hatchUnit * 1.5,
            headCenter.dy - hatchUnit * 3.8,
          )
          ..close();
        canvas.drawPath(crestPath, secondaryPaint);
        break;
      case PetSpecies.voidDrake:
        // Tiny curved obsidian horns
        for (int dir in [-1, 1]) {
          final horn = Path()
            ..moveTo(
              headCenter.dx + dir * hatchUnit * 2.0,
              headCenter.dy - hatchUnit * 3.2,
            )
            ..lineTo(
              headCenter.dx + dir * hatchUnit * 4.0,
              headCenter.dy - hatchUnit * 5.5,
            )
            ..lineTo(
              headCenter.dx + dir * hatchUnit * 3.2,
              headCenter.dy - hatchUnit * 2.5,
            )
            ..close();
          canvas.drawPath(horn, secondaryPaint);
        }
        break;
      case PetSpecies.tideSerpent:
        // Aquatic fin ears
        for (int dir in [-1, 1]) {
          final fin = Path()
            ..moveTo(
              headCenter.dx + dir * hatchUnit * 3.0,
              headCenter.dy - hatchUnit * 2.0,
            )
            ..quadraticBezierTo(
              headCenter.dx + dir * hatchUnit * 5.2,
              headCenter.dy - hatchUnit * 3.5,
              headCenter.dx + dir * hatchUnit * 4.5,
              headCenter.dy,
            )
            ..close();
          canvas.drawPath(fin, secondaryPaint);
        }
        break;
      case PetSpecies.crystalGolem:
        // Floating baby crystal prism on head
        final prism = Path()
          ..moveTo(headCenter.dx, headCenter.dy - hatchUnit * 5.5)
          ..lineTo(
            headCenter.dx + hatchUnit * 1.8,
            headCenter.dy - hatchUnit * 3.8,
          )
          ..lineTo(headCenter.dx, headCenter.dy - hatchUnit * 2.5)
          ..lineTo(
            headCenter.dx - hatchUnit * 1.8,
            headCenter.dy - hatchUnit * 3.8,
          )
          ..close();
        canvas.drawPath(prism, secondaryPaint);
        break;
      default:
        // Stylized fantasy ears
        final leftEarCenter = Offset(
          headCenter.dx - (hatchUnit * 3.2),
          headCenter.dy - (hatchUnit * 3.2),
        );
        final rightEarCenter = Offset(
          headCenter.dx + (hatchUnit * 3.2),
          headCenter.dy - (hatchUnit * 3.2),
        );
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

    final hatPaint = Paint()..color = basePaint.color.withValues(alpha: 0.95);
    final hatPath = Path()
      ..moveTo(
        headCenter.dx - (hatchUnit * 3.5),
        headCenter.dy - (hatchUnit * 3.0),
      )
      ..quadraticBezierTo(
        headCenter.dx,
        headCenter.dy - (hatchUnit * 6.5),
        headCenter.dx + (hatchUnit * 3.5),
        headCenter.dy - (hatchUnit * 3.0),
      )
      ..lineTo(
        headCenter.dx + (hatchUnit * 2.0),
        headCenter.dy - (hatchUnit * 2.2),
      )
      ..lineTo(
        headCenter.dx + (hatchUnit * 0.5),
        headCenter.dy - (hatchUnit * 3.0),
      )
      ..lineTo(
        headCenter.dx - (hatchUnit * 1.0),
        headCenter.dy - (hatchUnit * 2.0),
      )
      ..close();
    canvas.drawPath(hatPath, hatPaint);

    final leftEye = Offset(
      headCenter.dx - (hatchUnit * 1.8),
      headCenter.dy - (hatchUnit * 0.5),
    );
    final rightEye = Offset(
      headCenter.dx + (hatchUnit * 1.8),
      headCenter.dy - (hatchUnit * 0.5),
    );

    _paintEye(
      canvas,
      leftEye,
      hatchUnit * 1.0,
      darkPaint,
      whitePaint,
      isBlinking,
    );
    _paintEye(
      canvas,
      rightEye,
      hatchUnit * 1.0,
      darkPaint,
      whitePaint,
      isBlinking,
    );

    // Species-specific facial feature
    if (species == PetSpecies.stormEagle) {
      final beak = Path()
        ..moveTo(
          headCenter.dx - hatchUnit * 0.8,
          headCenter.dy + hatchUnit * 0.6,
        )
        ..lineTo(
          headCenter.dx + hatchUnit * 0.8,
          headCenter.dy + hatchUnit * 0.6,
        )
        ..lineTo(headCenter.dx, headCenter.dy + hatchUnit * 1.8)
        ..close();
      canvas.drawPath(beak, secondaryPaint);
    } else if (species == PetSpecies.crystalGolem) {
      final gem = Path()
        ..moveTo(headCenter.dx, headCenter.dy + hatchUnit * 0.3)
        ..lineTo(
          headCenter.dx + hatchUnit * 0.6,
          headCenter.dy + hatchUnit * 1.0,
        )
        ..lineTo(headCenter.dx, headCenter.dy + hatchUnit * 1.7)
        ..lineTo(
          headCenter.dx - hatchUnit * 0.6,
          headCenter.dy + hatchUnit * 1.0,
        )
        ..close();
      canvas.drawPath(gem, secondaryPaint);
    } else {
      canvas.drawCircle(
        Offset(headCenter.dx, headCenter.dy + (hatchUnit * 1.0)),
        hatchUnit * 0.38,
        darkPaint,
      );
    }

    final shellCenter = Offset(center.dx, center.dy + (hatchUnit * 3.5));
    final shellBounds = Rect.fromCenter(
      center: shellCenter,
      width: hatchUnit * 10.5,
      height: hatchUnit * 9.6,
    );
    // Cream / Ivory cracked eggshell (#F4EFE6) with soft volumetric shadow (#E5DFD3) - NEVER fur color!
    final shellPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.25, -0.4),
        radius: 0.95,
        colors: const [
          Color(0xFFFAF7F2),
          Color(0xFFF4EFE6),
          Color(0xFFE5DFD3),
        ],
        stops: const [0.0, 0.55, 1.0],
      ).createShader(shellBounds);

    final bottomShell = Path()
      ..moveTo(
        shellCenter.dx - (hatchUnit * 5.2),
        shellCenter.dy - (hatchUnit * 2.0),
      )
      ..lineTo(
        shellCenter.dx - (hatchUnit * 3.2),
        shellCenter.dy - (hatchUnit * 0.6),
      )
      ..lineTo(
        shellCenter.dx - (hatchUnit * 1.8),
        shellCenter.dy - (hatchUnit * 2.2),
      )
      ..lineTo(shellCenter.dx, shellCenter.dy - (hatchUnit * 0.8))
      ..lineTo(
        shellCenter.dx + (hatchUnit * 1.8),
        shellCenter.dy - (hatchUnit * 2.2),
      )
      ..lineTo(
        shellCenter.dx + (hatchUnit * 3.2),
        shellCenter.dy - (hatchUnit * 0.6),
      )
      ..lineTo(
        shellCenter.dx + (hatchUnit * 5.2),
        shellCenter.dy - (hatchUnit * 2.0),
      )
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

    // Subtle ivory eggshell rim
    final rimPaint = Paint()
      ..color = const Color(0xFFDCD4C6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    canvas.drawPath(bottomShell, rimPaint);

    // Subtle species egg pattern band
    final bandPaint = Paint()
      ..color = species.secondaryColor.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeJoin = StrokeJoin.round;
    final bandPath = Path();
    for (double x = -3.5; x <= 3.5; x += 1.4) {
      final px = shellCenter.dx + (x * hatchUnit);
      final py =
          shellCenter.dy +
          ((x.toInt() % 2 == 0) ? hatchUnit * 1.8 : hatchUnit * 0.8);
      if (x == -3.5) {
        bandPath.moveTo(px, py);
      } else {
        bandPath.lineTo(px, py);
      }
    }
    canvas.drawPath(bandPath, bandPaint);

    _paintSpeciesMarkings(canvas, size, center, unit, PetStage.hatchling);

    // Cute baby paws peeking over the ivory shell rim
    final leftPaw = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(
          headCenter.dx - (hatchUnit * 2.2),
          shellCenter.dy - (hatchUnit * 1.5),
        ),
        width: hatchUnit * 1.8,
        height: hatchUnit * 1.4,
      ),
      Radius.circular(hatchUnit * 0.7),
    );
    final rightPaw = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(
          headCenter.dx + (hatchUnit * 2.2),
          shellCenter.dy - (hatchUnit * 1.5),
        ),
        width: hatchUnit * 1.8,
        height: hatchUnit * 1.4,
      ),
      Radius.circular(hatchUnit * 0.7),
    );
    canvas.drawRRect(leftPaw, basePaint);
    canvas.drawRRect(rightPaw, basePaint);
  }

  void _paintBaby(Canvas canvas, Size size, Offset center, double unit) {
    // Babies stay readable at small sizes. Their species markings, not a
    // generic magical overlay, communicate that they are still growing.
    _paintCreature(canvas, size, center, unit, scale: 0.74, isAdult: false);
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
        _paintStormEagle(
          canvas,
          center,
          sUnit,
          basePaint,
          secondaryPaint,
          whitePaint,
          darkPaint,
          isAdult,
        );
        break;
      case PetSpecies.voidDrake:
        _paintVoidDrake(
          canvas,
          center,
          sUnit,
          basePaint,
          secondaryPaint,
          whitePaint,
          darkPaint,
          isAdult,
        );
        break;
      case PetSpecies.tideSerpent:
        _paintTideSerpent(
          canvas,
          center,
          sUnit,
          basePaint,
          secondaryPaint,
          whitePaint,
          darkPaint,
          isAdult,
        );
        break;
      case PetSpecies.crystalGolem:
        _paintCrystalGolem(
          canvas,
          center,
          sUnit,
          basePaint,
          secondaryPaint,
          whitePaint,
          darkPaint,
          isAdult,
        );
        break;
      case PetSpecies.cyberLynx:
        _paintCyberLynx(
          canvas,
          center,
          sUnit,
          basePaint,
          secondaryPaint,
          whitePaint,
          darkPaint,
          isAdult,
        );
        break;
      case PetSpecies.emberWolf:
        _paintEmberWolf(
          canvas,
          center,
          sUnit,
          basePaint,
          secondaryPaint,
          whitePaint,
          darkPaint,
          isAdult,
        );
        break;
      case PetSpecies.phantomCat:
        _paintPhantomCat(
          canvas,
          center,
          sUnit,
          basePaint,
          secondaryPaint,
          whitePaint,
          darkPaint,
          isAdult,
        );
        break;
      case PetSpecies.forestFox:
        _paintForestFox(
          canvas,
          center,
          sUnit,
          basePaint,
          secondaryPaint,
          whitePaint,
          darkPaint,
          isAdult,
        );
        break;
      case PetSpecies.ironBear:
        _paintIronBear(
          canvas,
          center,
          sUnit,
          basePaint,
          secondaryPaint,
          whitePaint,
          darkPaint,
          isAdult,
        );
        break;
      case PetSpecies.snowLeopard:
        _paintSnowLeopard(
          canvas,
          center,
          sUnit,
          basePaint,
          secondaryPaint,
          whitePaint,
          darkPaint,
          isAdult,
        );
        break;
      case PetSpecies.redPanda:
        _paintRedPanda(
          canvas,
          center,
          sUnit,
          basePaint,
          secondaryPaint,
          whitePaint,
          darkPaint,
          isAdult,
        );
        break;
    }

    // Cute rosy cheeks and chubby paw pads for Baby stage
    if (!isAdult) {
      final blushPaint = Paint()
        ..color = const Color(0xFFFB7185).withValues(alpha: 0.55);
      final headCenter = Offset(center.dx, center.dy - sUnit * 1.6);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(
            headCenter.dx - sUnit * 3.4,
            headCenter.dy + sUnit * 1.5,
          ),
          width: sUnit * 2.0,
          height: sUnit * 1.1,
        ),
        blushPaint,
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(
            headCenter.dx + sUnit * 3.4,
            headCenter.dy + sUnit * 1.5,
          ),
          width: sUnit * 2.0,
          height: sUnit * 1.1,
        ),
        blushPaint,
      );

      // Baby Paw Pads
      final pawPadPaint = Paint()
        ..color = const Color(0xFFFDA4AF).withValues(alpha: 0.85);
      for (int dir in [-1, 1]) {
        canvas.drawCircle(
          Offset(center.dx + dir * sUnit * 2.4, center.dy + sUnit * 5.4),
          sUnit * 0.55,
          pawPadPaint,
        );
      }
    }

    // Woodland leaf bandana/cape & ambient fireflies for Stage 4 Adult Guardian
    if (isAdult) {
      final bandanaPath = Path()
        ..moveTo(center.dx - sUnit * 3.4, center.dy + sUnit * 0.4)
        ..cubicTo(
          center.dx - sUnit * 1.8,
          center.dy + sUnit * 1.6,
          center.dx + sUnit * 1.8,
          center.dy + sUnit * 1.6,
          center.dx + sUnit * 3.4,
          center.dy + sUnit * 0.4,
        )
        ..lineTo(center.dx + sUnit * 0.8, center.dy + sUnit * 2.8)
        ..lineTo(center.dx, center.dy + sUnit * 3.6)
        ..lineTo(center.dx - sUnit * 0.8, center.dy + sUnit * 2.8)
        ..close();
      final bandanaPaint = Paint()
        ..color = const Color(0xFF2D6A4F)
        ..style = PaintingStyle.fill;
      canvas.drawPath(bandanaPath, bandanaPaint);

      // Gold leaf clasp
      canvas.drawCircle(
        Offset(center.dx, center.dy + sUnit * 1.5),
        sUnit * 0.55,
        Paint()..color = const Color(0xFFF59E0B),
      );

      // Ambient floating fireflies
      final fireflyPaint = Paint()
        ..color = const Color(0xFFFDE047)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5);
      final fireflyCore = Paint()..color = const Color(0xFFFEF08A);
      for (int i = 0; i < 4; i++) {
        final fAngle = (animValue * 2 * math.pi) + (i * math.pi / 2);
        final fx = center.dx + math.cos(fAngle) * (sUnit * 6.0 + (i * 3));
        final fy =
            center.dy + math.sin(fAngle * 1.4) * (sUnit * 4.5) - (sUnit * 1.0);
        canvas.drawCircle(Offset(fx, fy), 2.5, fireflyPaint);
        canvas.drawCircle(Offset(fx, fy), 1.2, fireflyCore);
      }
    }
  }

  // 1. Storm Eagle: Avian Lightning Raptor (Anatomical Wings, Curved Hook Beak, Feathered Crest, Raptor Talons)
  void _paintStormEagle(
    Canvas canvas,
    Offset center,
    double u,
    Paint base,
    Paint sec,
    Paint white,
    Paint dark,
    bool isAdult,
  ) {
    final goldPaint = Paint()..color = const Color(0xFFFDE047);
    final beakPaint = Paint()..color = const Color(0xFFF59E0B);
    final talonColor = const Color(0xFFD97706);
    final headCenter = Offset(center.dx, center.dy - u * 2.2);
    final bodyBounds = Rect.fromCenter(
      center: Offset(center.dx, center.dy + u * 1.5),
      width: u * 7.5,
      height: u * 7.5,
    );
    final eaglePaint = _volumetricPaint(
      bodyBounds,
      species.baseColor,
      shadowColor: const Color(0xFF0F172A),
    );

    if (isAdult) {
      // Lightning Tail Feathers for Adult with layered depth
      final tailPath = Path()
        ..moveTo(center.dx, center.dy + u * 3.5)
        ..lineTo(center.dx - u * 2.8, center.dy + u * 7.0)
        ..lineTo(center.dx - u * 1.0, center.dy + u * 5.8)
        ..lineTo(center.dx, center.dy + u * 8.2)
        ..lineTo(center.dx + u * 1.0, center.dy + u * 5.8)
        ..lineTo(center.dx + u * 2.8, center.dy + u * 7.0)
        ..close();
      canvas.drawPath(tailPath, goldPaint);
      canvas.drawPath(
        tailPath,
        Paint()
          ..color = const Color(0xFFB45309).withValues(alpha: 0.35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );

      // Sweeping Aerodynamic Volumetric Wings
      for (int dir in [-1, 1]) {
        final wingFlap = math.sin(breathOffset * 0.5) * 0.1;
        canvas.save();
        canvas.translate(center.dx + dir * u * 3.0, center.dy);
        canvas.rotate(dir * wingFlap);
        canvas.translate(-(center.dx + dir * u * 3.0), -center.dy);

        final wingBounds = Rect.fromLTWH(
          center.dx + dir * u * 2.0,
          center.dy - u * 5.0,
          u * 7.0,
          u * 8.0,
        );
        final wingShade = _volumetricPaint(
          wingBounds,
          species.baseColor,
          shadowColor: const Color(0xFF1E293B),
        );

        final wingPath = Path()
          ..moveTo(center.dx + dir * u * 2.5, center.dy - u * 1.5)
          ..cubicTo(
            center.dx + dir * u * 6.5,
            center.dy - u * 5.0,
            center.dx + dir * u * 9.2,
            center.dy - u * 1.5,
            center.dx + dir * u * 8.0,
            center.dy + u * 2.8,
          )
          ..lineTo(center.dx + dir * u * 5.8, center.dy + u * 1.6)
          ..lineTo(center.dx + dir * u * 4.6, center.dy + u * 3.2)
          ..lineTo(center.dx + dir * u * 3.0, center.dy + u * 2.0)
          ..close();
        canvas.drawPath(wingPath, wingShade);

        // Electric Feather Tips
        final featherPath = Path()
          ..moveTo(center.dx + dir * u * 4.8, center.dy + u * 0.6)
          ..lineTo(center.dx + dir * u * 8.0, center.dy + u * 2.8)
          ..lineTo(center.dx + dir * u * 5.8, center.dy + u * 1.6)
          ..close();
        canvas.drawPath(featherPath, goldPaint);
        canvas.restore();
      }
    } else {
      // Downy winglets
      for (int dir in [-1, 1]) {
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(center.dx + dir * u * 3.4, center.dy + u * 1.4),
            width: u * 2.6,
            height: u * 3.8,
          ),
          eaglePaint,
        );
        canvas.drawCircle(
          Offset(center.dx + dir * u * 3.6, center.dy + u * 2.2),
          u * 0.9,
          goldPaint,
        );
      }
    }

    // Contoured Avian Torso
    final bodyPath = _buildOrganicTorso(
      Offset(center.dx, center.dy + u * 1.5),
      u * 7.2,
      u * 7.4,
    );
    canvas.drawPath(bodyPath, eaglePaint);

    // Golden Chest Plumage Crest
    final crestPath = Path()
      ..moveTo(center.dx - u * 2.0, center.dy - u * 0.6)
      ..lineTo(center.dx, center.dy + u * 3.2)
      ..lineTo(center.dx + u * 2.0, center.dy - u * 0.6)
      ..lineTo(center.dx, center.dy + u * 1.0)
      ..close();
    canvas.drawPath(crestPath, goldPaint);

    // Raptor Head Crown / Feather Crest
    if (isAdult) {
      final crownPath = Path()
        ..moveTo(headCenter.dx - u * 2.5, headCenter.dy - u * 2.0)
        ..lineTo(headCenter.dx, headCenter.dy - u * 6.2)
        ..lineTo(headCenter.dx + u * 2.5, headCenter.dy - u * 2.0)
        ..close();
      canvas.drawPath(crownPath, goldPaint);
    } else {
      canvas.drawCircle(
        Offset(headCenter.dx, headCenter.dy - u * 3.2),
        u * 1.0,
        goldPaint,
      );
    }

    // Contoured Raptor Cranium
    final headBounds = Rect.fromCenter(
      center: headCenter,
      width: u * 8.0,
      height: u * 6.8,
    );
    final headPaint = _volumetricPaint(
      headBounds,
      species.baseColor,
      shadowColor: const Color(0xFF1E293B),
    );
    final headPath = _buildOrganicHead(
      headCenter,
      u * (isAdult ? 7.6 : 8.4),
      u * 6.4,
    );
    canvas.drawPath(headPath, headPaint);

    // Eyes: glistening lifelike raptor eyes
    _paintEye(
      canvas,
      Offset(headCenter.dx - u * 1.8, headCenter.dy - u * 0.5),
      u * 0.8,
      dark,
      white,
      isBlinking,
      isFierce: isAdult,
      isBaby: !isAdult,
    );
    _paintEye(
      canvas,
      Offset(headCenter.dx + u * 1.8, headCenter.dy - u * 0.5),
      u * 0.8,
      dark,
      white,
      isBlinking,
      isFierce: isAdult,
      isBaby: !isAdult,
    );

    // Anatomical Hooked Beak with Cere
    final cerePath = Path()
      ..moveTo(headCenter.dx - u * 1.3, headCenter.dy + u * 0.2)
      ..lineTo(headCenter.dx + u * 1.3, headCenter.dy + u * 0.2)
      ..lineTo(headCenter.dx, headCenter.dy + u * 0.9)
      ..close();
    canvas.drawPath(cerePath, Paint()..color = const Color(0xFF78350F));

    final beakPath = Path()
      ..moveTo(headCenter.dx - u * 1.2, headCenter.dy + u * 0.5)
      ..cubicTo(
        headCenter.dx + u * 0.5,
        headCenter.dy + u * 0.5,
        headCenter.dx + u * 1.2,
        headCenter.dy + u * 0.9,
        headCenter.dx + u * 0.8,
        headCenter.dy + u * 2.2,
      )
      ..cubicTo(
        headCenter.dx + u * 0.2,
        headCenter.dy + u * 3.2,
        headCenter.dx - u * 0.4,
        headCenter.dy + u * 3.2,
        headCenter.dx - u * 0.2,
        headCenter.dy + u * 2.0,
      )
      ..lineTo(headCenter.dx - u * 1.2, headCenter.dy + u * 0.8)
      ..close();
    canvas.drawPath(beakPath, beakPaint);
    // Beak specular sheen
    canvas.drawLine(
      Offset(headCenter.dx - u * 0.4, headCenter.dy + u * 0.8),
      Offset(headCenter.dx, headCenter.dy + u * 2.2),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.65)
        ..strokeWidth = 1.2,
    );

    // Raptor Talons with grasping curved claws
    for (int dir in [-1, 1]) {
      final talonX = center.dx + dir * u * 2.2;
      final talonY = center.dy + u * 5.2;
      final talonPaint = Paint()
        ..color = talonColor
        ..strokeWidth = 2.8
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        Offset(talonX, talonY),
        Offset(talonX - u * 0.8, talonY + u * 1.4),
        talonPaint,
      );
      canvas.drawLine(
        Offset(talonX, talonY),
        Offset(talonX, talonY + u * 1.6),
        talonPaint,
      );
      canvas.drawLine(
        Offset(talonX, talonY),
        Offset(talonX + u * 0.8, talonY + u * 1.4),
        talonPaint,
      );

      // Black claw tips
      final clawPaint = Paint()
        ..color = const Color(0xFF0F172A)
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        Offset(talonX - u * 0.8, talonY + u * 1.4),
        Offset(talonX - u * 1.1, talonY + u * 1.8),
        clawPaint,
      );
      canvas.drawLine(
        Offset(talonX, talonY + u * 1.6),
        Offset(talonX, talonY + u * 2.1),
        clawPaint,
      );
      canvas.drawLine(
        Offset(talonX + u * 0.8, talonY + u * 1.4),
        Offset(talonX + u * 1.1, talonY + u * 1.8),
        clawPaint,
      );
    }
  }

  // 2. Void Drake: Cosmic Dragon (Anatomical Horns, Bat Wings, Leathery Scales, Blade Tail)
  void _paintVoidDrake(
    Canvas canvas,
    Offset center,
    double u,
    Paint base,
    Paint sec,
    Paint white,
    Paint dark,
    bool isAdult,
  ) {
    final headCenter = Offset(center.dx, center.dy - u * 2.0);
    final bodyBounds = Rect.fromCenter(
      center: Offset(center.dx, center.dy + u * 1.5),
      width: u * 8.0,
      height: u * 8.2,
    );
    final drakePaint = _volumetricPaint(
      bodyBounds,
      species.baseColor,
      shadowColor: const Color(0xFF1E0638),
    );

    if (isAdult) {
      // Spined Dragon Tail with Arrowhead Blade
      final tailPath = Path()
        ..moveTo(center.dx - u * 1.5, center.dy + u * 3.0)
        ..cubicTo(
          center.dx - u * 6.5,
          center.dy + u * 2.5,
          center.dx - u * 8.0,
          center.dy - u * 1.0,
          center.dx - u * 6.2,
          center.dy - u * 2.8,
        )
        ..lineTo(center.dx - u * 8.0, center.dy - u * 4.4) // Arrow blade tip
        ..lineTo(center.dx - u * 4.8, center.dy - u * 2.8)
        ..close();
      canvas.drawPath(tailPath, sec);

      // Sweeping Draconic Bat Wings with Volumetric Membrane
      for (int dir in [-1, 1]) {
        final wingBounds = Rect.fromLTWH(
          center.dx + dir * u * 2.0,
          center.dy - u * 5.5,
          u * 7.5,
          u * 8.5,
        );
        final wingPaint = _volumetricPaint(
          wingBounds,
          species.secondaryColor,
          shadowColor: const Color(0xFF2E1065),
        );

        final wingPath = Path()
          ..moveTo(center.dx + dir * u * 2.0, center.dy - u * 0.5)
          ..lineTo(
            center.dx + dir * u * 8.2,
            center.dy - u * 5.4,
          ) // Upper wing tip
          ..lineTo(center.dx + dir * u * 6.4, center.dy - u * 1.6)
          ..lineTo(center.dx + dir * u * 8.6, center.dy + u * 0.6)
          ..lineTo(center.dx + dir * u * 5.8, center.dy + u * 1.8)
          ..lineTo(center.dx + dir * u * 6.8, center.dy + u * 3.4)
          ..lineTo(center.dx + dir * u * 2.5, center.dy + u * 2.2)
          ..close();
        canvas.drawPath(wingPath, wingPaint);

        // Wing Bone Phalanges
        final bonePaint = Paint()
          ..color = const Color(0xFF0F172A)
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke;
        final wingBone = Path()
          ..moveTo(center.dx + dir * u * 2.0, center.dy - u * 0.5)
          ..lineTo(center.dx + dir * u * 8.2, center.dy - u * 5.4);
        canvas.drawPath(wingBone, bonePaint);
      }
    } else {
      // Cute baby dragon nub tail
      final babyTail = Path()
        ..moveTo(center.dx - u * 1.5, center.dy + u * 3.0)
        ..cubicTo(
          center.dx - u * 4.5,
          center.dy + u * 2.5,
          center.dx - u * 5.5,
          center.dy + u * 1.0,
          center.dx - u * 4.5,
          center.dy - u * 0.5,
        )
        ..close();
      canvas.drawPath(babyTail, sec);

      for (int dir in [-1, 1]) {
        final wingPath = Path()
          ..moveTo(center.dx + dir * u * 2.0, center.dy + u * 0.5)
          ..lineTo(center.dx + dir * u * 5.0, center.dy - u * 2.8)
          ..lineTo(center.dx + dir * u * 4.4, center.dy + u * 0.2)
          ..lineTo(center.dx + dir * u * 5.5, center.dy + u * 2.0)
          ..lineTo(center.dx + dir * u * 2.2, center.dy + u * 2.2)
          ..close();
        canvas.drawPath(wingPath, sec);
      }
    }

    // Contoured Muscular Dragon Torso
    final bodyPath = _buildOrganicTorso(
      Offset(center.dx, center.dy + u * 1.5),
      u * 7.8,
      u * 8.0,
    );
    canvas.drawPath(bodyPath, drakePaint);

    // Segmented Shaded Underbelly Scutes
    for (int i = 0; i < (isAdult ? 4 : 3); i++) {
      final plateY = center.dy - u * 0.6 + (i * u * 1.5);
      final plate = Path()
        ..moveTo(center.dx - u * 2.0, plateY)
        ..lineTo(center.dx, plateY + u * 1.1)
        ..lineTo(center.dx + u * 2.0, plateY)
        ..close();
      canvas.drawPath(
        plate,
        Paint()..color = species.secondaryColor.withValues(alpha: 0.85),
      );
      canvas.drawPath(
        plate,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.2)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0,
      );
    }

    if (isAdult) {
      // Sweeping Draconic Horns with Volumetric Shading
      for (int dir in [-1, 1]) {
        final hornPath = Path()
          ..moveTo(headCenter.dx + dir * u * 1.8, headCenter.dy - u * 2.0)
          ..cubicTo(
            headCenter.dx + dir * u * 4.2,
            headCenter.dy - u * 4.8,
            headCenter.dx + dir * u * 5.4,
            headCenter.dy - u * 6.5,
            headCenter.dx + dir * u * 3.8,
            headCenter.dy - u * 7.5,
          )
          ..lineTo(headCenter.dx + dir * u * 1.0, headCenter.dy - u * 2.5)
          ..close();
        canvas.drawPath(hornPath, Paint()..color = const Color(0xFF0F172A));

        // Glowing Horn Tip Rune
        canvas.drawCircle(
          Offset(headCenter.dx + dir * u * 3.8, headCenter.dy - u * 7.5),
          u * 0.6,
          sec,
        );
        canvas.drawCircle(
          Offset(headCenter.dx + dir * u * 3.8, headCenter.dy - u * 7.5),
          u * 0.25,
          Paint()..color = Colors.white,
        );
      }
    } else {
      for (int dir in [-1, 1]) {
        canvas.drawCircle(
          Offset(headCenter.dx + dir * u * 2.2, headCenter.dy - u * 3.2),
          u * 0.9,
          sec,
        );
      }
    }

    // Contoured Draconic Head
    final headBounds = Rect.fromCenter(
      center: headCenter,
      width: u * 8.2,
      height: u * 7.0,
    );
    final headPaint = _volumetricPaint(
      headBounds,
      species.baseColor,
      shadowColor: const Color(0xFF1E0638),
    );
    final headPath = _buildOrganicHead(
      headCenter,
      u * (isAdult ? 8.2 : 8.8),
      u * 6.6,
    );
    canvas.drawPath(headPath, headPaint);

    // Fierce or Baby Dragon Eyes
    _paintEye(
      canvas,
      Offset(headCenter.dx - u * 1.7, headCenter.dy - u * 0.3),
      u * 0.8,
      dark,
      white,
      isBlinking,
      isFierce: isAdult,
      isBaby: !isAdult,
    );
    _paintEye(
      canvas,
      Offset(headCenter.dx + u * 1.7, headCenter.dy - u * 0.3),
      u * 0.8,
      dark,
      white,
      isBlinking,
      isFierce: isAdult,
      isBaby: !isAdult,
    );

    // Dragon Limbs & Claw Talons
    for (int dir in [-1, 1]) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(center.dx + dir * u * 3.4, center.dy + u * 3.6),
          width: u * 3.2,
          height: u * 4.6,
        ),
        drakePaint,
      );

      final footX = center.dx + dir * u * 3.0;
      final footY = center.dy + u * 6.6;

      if (isAdult) {
        final talonPaint = Paint()
          ..color = const Color(0xFF0F172A)
          ..strokeWidth = 2.6
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(
          Offset(footX, footY),
          Offset(footX - u * 0.8, footY + u * 0.9),
          talonPaint,
        );
        canvas.drawLine(
          Offset(footX, footY),
          Offset(footX, footY + u * 1.1),
          talonPaint,
        );
        canvas.drawLine(
          Offset(footX, footY),
          Offset(footX + u * 0.8, footY + u * 0.9),
          talonPaint,
        );
        canvas.drawCircle(Offset(footX, footY), u * 0.6, sec);
      } else {
        canvas.drawCircle(Offset(footX, footY), u * 0.75, sec);
      }
    }
  }

  // 3. Tide Serpent: Oceanic Leviathan (Fluid S-Curves, Translucent Fins, Glowing Pearl)
  void _paintTideSerpent(
    Canvas canvas,
    Offset center,
    double u,
    Paint base,
    Paint sec,
    Paint white,
    Paint dark,
    bool isAdult,
  ) {
    final pearlPaint = Paint()..color = const Color(0xFFFDE047);
    final waveY = math.sin(breathOffset * 0.6) * u * 0.8;
    final bodyBounds = Rect.fromCenter(
      center: center,
      width: u * 12.0,
      height: u * 14.0,
    );

    if (isAdult) {
      // Fluid Cylindrical Serpentine Body
      final serpentBody = Path()
        ..moveTo(center.dx, center.dy - u * 2.5)
        ..cubicTo(
          center.dx + u * 5.0,
          center.dy - u * 0.5,
          center.dx + u * 4.5,
          center.dy + u * 3.5,
          center.dx,
          center.dy + u * 4.0,
        )
        ..cubicTo(
          center.dx - u * 4.5,
          center.dy + u * 4.5,
          center.dx - u * 6.0,
          center.dy + u * 6.8 + waveY,
          center.dx - u * 2.8,
          center.dy + u * 7.4 + waveY,
        );
      final bodyStroke = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            species.baseColor,
            const Color(0xFF0D9488),
            const Color(0xFF042F2E),
          ],
        ).createShader(bodyBounds)
        ..style = PaintingStyle.stroke
        ..strokeWidth = u * 5.4
        ..strokeCap = StrokeCap.round;
      canvas.drawPath(serpentBody, bodyStroke);

      // Bioluminescent Scale Belly Spine
      final bellyStroke = Paint()
        ..color = const Color(0xFF5EEAD4).withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = u * 2.2
        ..strokeCap = StrokeCap.round;
      canvas.drawPath(serpentBody, bellyStroke);

      // Translucent Layered Fluke Tail
      final flukePath = Path()
        ..moveTo(center.dx - u * 2.8, center.dy + u * 7.4 + waveY)
        ..cubicTo(
          center.dx - u * 6.0,
          center.dy + u * 6.2 + waveY,
          center.dx - u * 7.5,
          center.dy + u * 8.8 + waveY,
          center.dx - u * 4.8,
          center.dy + u * 9.8 + waveY,
        )
        ..lineTo(center.dx - u * 2.8, center.dy + u * 7.4 + waveY)
        ..cubicTo(
          center.dx - u * 0.6,
          center.dy + u * 8.8 + waveY,
          center.dx + u * 1.8,
          center.dy + u * 9.8 + waveY,
          center.dx - u * 0.6,
          center.dy + u * 7.6 + waveY,
        )
        ..close();
      canvas.drawPath(flukePath, sec);
      canvas.drawPath(
        flukePath,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.4)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
    } else {
      final babyBody = Path()
        ..moveTo(center.dx, center.dy - u * 1.5)
        ..cubicTo(
          center.dx + u * 3.5,
          center.dy + u * 0.5,
          center.dx + u * 2.5,
          center.dy + u * 4.0,
          center.dx - u * 1.5,
          center.dy + u * 5.0 + waveY,
        );
      final bodyStroke = Paint()
        ..color = base.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = u * 4.8
        ..strokeCap = StrokeCap.round;
      canvas.drawPath(babyBody, bodyStroke);
      canvas.drawCircle(
        Offset(center.dx - u * 1.5, center.dy + u * 5.0 + waveY),
        u * 1.3,
        sec,
      );
    }

    // Hydrodynamic Fin Horns
    final headCenter = Offset(center.dx, center.dy - u * (isAdult ? 2.5 : 1.8));
    for (int dir in [-1, 1]) {
      final finH = isAdult ? u * 6.0 : u * 4.0;
      final finPath = Path()
        ..moveTo(headCenter.dx + dir * u * 2.0, headCenter.dy - u * 1.0)
        ..lineTo(
          headCenter.dx + dir * finH,
          headCenter.dy - u * (isAdult ? 4.8 : 3.2),
        )
        ..lineTo(headCenter.dx + dir * u * 3.8, headCenter.dy - u * 2.0)
        ..lineTo(headCenter.dx + dir * u * 4.8, headCenter.dy)
        ..close();
      canvas.drawPath(finPath, sec);
      canvas.drawPath(
        finPath,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0,
      );
    }

    // Contoured Head
    final headBounds = Rect.fromCenter(
      center: headCenter,
      width: u * 7.5,
      height: u * 6.5,
    );
    final headPaint = _volumetricPaint(
      headBounds,
      species.baseColor,
      shadowColor: const Color(0xFF042F2E),
    );
    final headPath = _buildOrganicHead(
      headCenter,
      u * (isAdult ? 7.2 : 8.0),
      u * (isAdult ? 5.8 : 6.4),
    );
    canvas.drawPath(headPath, headPaint);

    // Forehead Ocean Pearl Gem with Specular Radiance
    canvas.drawCircle(
      Offset(headCenter.dx, headCenter.dy - u * 1.6),
      u * (isAdult ? 1.0 : 0.8),
      pearlPaint,
    );
    canvas.drawCircle(
      Offset(headCenter.dx - u * 0.25, headCenter.dy - u * 1.85),
      u * 0.35,
      Paint()..color = Colors.white,
    );

    // Serene Aquatic Eyes
    _paintEye(
      canvas,
      Offset(headCenter.dx - u * 1.6, headCenter.dy - u * 0.2),
      u * 0.75,
      dark,
      white,
      isBlinking,
      isFierce: isAdult,
      isBaby: !isAdult,
    );
    _paintEye(
      canvas,
      Offset(headCenter.dx + u * 1.6, headCenter.dy - u * 0.2),
      u * 0.75,
      dark,
      white,
      isBlinking,
      isFierce: isAdult,
      isBaby: !isAdult,
    );
  }

  // 4. Crystal Golem: Faceted Relic Titan (Diamond Core, Prismatic Bevels, Geometric Relic)
  void _paintCrystalGolem(
    Canvas canvas,
    Offset center,
    double u,
    Paint base,
    Paint sec,
    Paint white,
    Paint dark,
    bool isAdult,
  ) {
    final floatY = math.sin(animValue * 2 * math.pi) * u * 0.8;
    final bodyBounds = Rect.fromCenter(
      center: Offset(center.dx, center.dy + u * 1.5),
      width: u * 9.0,
      height: u * 8.5,
    );
    final stonePaint = _volumetricPaint(
      bodyBounds,
      species.baseColor,
      shadowColor: const Color(0xFF0F172A),
    );

    if (isAdult) {
      // Floating Levitating Shoulder Prisms for Adult with specular highlights
      for (int dir in [-1, 1]) {
        final prismCenter = Offset(
          center.dx + dir * u * 6.2,
          center.dy - u * 1.0 + dir * floatY,
        );
        final prismBounds = Rect.fromCenter(
          center: prismCenter,
          width: u * 3.0,
          height: u * 4.5,
        );
        final prismShade = _volumetricPaint(
          prismBounds,
          species.secondaryColor,
          shadowColor: const Color(0xFF0369A1),
        );

        final prismPath = Path()
          ..moveTo(prismCenter.dx, prismCenter.dy - u * 2.2)
          ..lineTo(prismCenter.dx + u * 1.5, prismCenter.dy)
          ..lineTo(prismCenter.dx, prismCenter.dy + u * 2.2)
          ..lineTo(prismCenter.dx - u * 1.5, prismCenter.dy)
          ..close();
        canvas.drawPath(prismPath, prismShade);
        canvas.drawPath(
          prismPath,
          Paint()
            ..color = Colors.white.withValues(alpha: 0.6)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4,
        );
      }
    }

    // Faceted Geometric Golem Torso with Beveled Lighting
    final torsoPath = Path()
      ..moveTo(center.dx, center.dy - u * 2.0)
      ..lineTo(center.dx + u * (isAdult ? 4.2 : 3.8), center.dy - u * 0.5)
      ..lineTo(center.dx + u * (isAdult ? 3.5 : 3.0), center.dy + u * 4.5)
      ..lineTo(center.dx, center.dy + u * 5.5)
      ..lineTo(center.dx - u * (isAdult ? 3.5 : 3.0), center.dy + u * 4.5)
      ..lineTo(center.dx - u * (isAdult ? 4.2 : 3.8), center.dy - u * 0.5)
      ..close();
    canvas.drawPath(torsoPath, stonePaint);
    // Facet facet bevel line
    canvas.drawLine(
      Offset(center.dx, center.dy - u * 2.0),
      Offset(center.dx, center.dy + u * 5.5),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.2)
        ..strokeWidth = 1.5,
    );

    // Glowing Central Runic Prism Core (Heart Eye)
    final coreCenter = Offset(center.dx, center.dy + u * 1.2);
    final corePath = Path()
      ..moveTo(coreCenter.dx, coreCenter.dy - u * (isAdult ? 2.0 : 1.4))
      ..lineTo(coreCenter.dx + u * (isAdult ? 1.8 : 1.2), coreCenter.dy)
      ..lineTo(coreCenter.dx, coreCenter.dy + u * (isAdult ? 2.0 : 1.4))
      ..lineTo(coreCenter.dx - u * (isAdult ? 1.8 : 1.2), coreCenter.dy)
      ..close();
    canvas.drawPath(corePath, Paint()..color = const Color(0xFF38BDF8));
    canvas.drawPath(
      corePath,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );
    // Core refraction glow
    canvas.drawCircle(
      coreCenter,
      u * 0.5,
      Paint()..color = Colors.white.withValues(alpha: 0.8),
    );

    // Faceted Golem Head (Diamond Brow)
    final headCenter = Offset(center.dx, center.dy - u * (isAdult ? 3.8 : 2.8));
    final headBounds = Rect.fromCenter(
      center: headCenter,
      width: u * 7.0,
      height: u * 6.0,
    );
    final headStone = _volumetricPaint(
      headBounds,
      species.baseColor,
      shadowColor: const Color(0xFF0F172A),
    );
    final headPath = Path()
      ..moveTo(headCenter.dx, headCenter.dy - u * (isAdult ? 2.8 : 2.2))
      ..lineTo(headCenter.dx + u * (isAdult ? 3.2 : 3.4), headCenter.dy)
      ..lineTo(headCenter.dx, headCenter.dy + u * (isAdult ? 1.8 : 1.5))
      ..lineTo(headCenter.dx - u * (isAdult ? 3.2 : 3.4), headCenter.dy)
      ..close();
    canvas.drawPath(headPath, headStone);
    canvas.drawPath(
      headPath,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.3)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    // Central Ancient Relic Eyes
    if (isAdult) {
      final eyeGlow = Paint()..color = const Color(0xFF67E8F9);
      canvas.drawCircle(
        Offset(headCenter.dx, headCenter.dy - u * 0.4),
        u * 1.1,
        eyeGlow,
      );
      canvas.drawCircle(
        Offset(headCenter.dx, headCenter.dy - u * 0.4),
        u * 0.5,
        Paint()..color = Colors.white,
      );
    } else {
      _paintEye(
        canvas,
        Offset(headCenter.dx - u * 1.4, headCenter.dy - u * 0.3),
        u * 0.75,
        dark,
        white,
        isBlinking,
        isFierce: false,
        isBaby: true,
      );
      _paintEye(
        canvas,
        Offset(headCenter.dx + u * 1.4, headCenter.dy - u * 0.3),
        u * 0.75,
        dark,
        white,
        isBlinking,
        isFierce: false,
        isBaby: true,
      );
    }

    // Faceted Boulder Arms and Crystal Fists
    for (int dir in [-1, 1]) {
      final armPath = Path()
        ..moveTo(center.dx + dir * u * 3.8, center.dy)
        ..lineTo(center.dx + dir * u * 5.6, center.dy + u * 2.2)
        ..lineTo(center.dx + dir * u * 4.8, center.dy + u * 5.0)
        ..lineTo(center.dx + dir * u * 3.2, center.dy + u * 4.2)
        ..close();
      canvas.drawPath(armPath, stonePaint);

      // Crystal Fist
      canvas.drawCircle(
        Offset(center.dx + dir * u * 4.8, center.dy + u * 5.2),
        u * (isAdult ? 1.3 : 0.9),
        sec,
      );
      canvas.drawCircle(
        Offset(center.dx + dir * u * 4.8, center.dy + u * 5.2),
        u * (isAdult ? 0.7 : 0.4),
        Paint()..color = Colors.white,
      );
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

  // 5. Cyber Lynx: Neon Tech Feline (Volumetric Anatomy, Visor, Contoured Fur, Neon Claws)
  void _paintCyberLynx(
    Canvas canvas,
    Offset center,
    double u,
    Paint base,
    Paint sec,
    Paint white,
    Paint dark,
    bool isAdult,
  ) {
    final cyanPaint = Paint()..color = const Color(0xFF06B6D4);
    final headCenter = Offset(center.dx, center.dy - u * 1.8);
    final bodyBounds = Rect.fromCenter(
      center: Offset(center.dx, center.dy + u * 1.8),
      width: u * 8.5,
      height: u * 8.2,
    );
    final lynxPaint = _volumetricPaint(
      bodyBounds,
      species.baseColor,
      shadowColor: const Color(0xFF0F172A),
    );

    if (isAdult) {
      // Twin Energetic Split Plasma Tails for Adult
      for (int dir in [-1, 1]) {
        final tailCurve = Path()
          ..moveTo(center.dx - u * 2.0, center.dy + u * 2.5)
          ..cubicTo(
            center.dx - u * 5.0,
            center.dy + u * 1.5,
            center.dx - u * 6.5,
            center.dy - u * 1.0 + (dir * u * 2.0),
            center.dx - u * 5.0,
            center.dy - u * 3.0 + (dir * u * 2.5),
          );
        canvas.drawPath(
          tailCurve,
          Paint()
            ..color = species.baseColor
            ..style = PaintingStyle.stroke
            ..strokeWidth = u * 1.6
            ..strokeCap = StrokeCap.round,
        );
        canvas.drawCircle(
          Offset(center.dx - u * 5.0, center.dy - u * 3.0 + (dir * u * 2.5)),
          u * 1.0,
          cyanPaint,
        );
      }
    } else {
      final babyTail = Path()
        ..moveTo(center.dx - u * 2.0, center.dy + u * 2.5)
        ..cubicTo(
          center.dx - u * 4.5,
          center.dy + u * 2.0,
          center.dx - u * 5.5,
          center.dy + u * 0.5,
          center.dx - u * 4.2,
          center.dy - u * 1.0,
        );
      canvas.drawPath(
        babyTail,
        Paint()
          ..color = species.baseColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = u * 1.4
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawCircle(
        Offset(center.dx - u * 4.2, center.dy - u * 1.0),
        u * 0.8,
        cyanPaint,
      );
    }

    // Contoured Feline Torso
    final bodyPath = _buildOrganicTorso(
      Offset(center.dx, center.dy + u * 1.8),
      u * 8.2,
      u * 8.0,
    );
    canvas.drawPath(bodyPath, lynxPaint);

    // Tech Circuit Collar Lines
    final circuitPaint = Paint()
      ..color = cyanPaint.color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawLine(
      Offset(center.dx - u * 2.5, center.dy + u * 0.5),
      Offset(center.dx + u * 2.5, center.dy + u * 0.5),
      circuitPaint,
    );
    canvas.drawLine(
      Offset(center.dx, center.dy + u * 0.5),
      Offset(center.dx, center.dy + u * 3.0),
      circuitPaint,
    );

    // Lynx Ears with neon tip plumes
    _paintRealisticEar(
      canvas,
      Offset(headCenter.dx - u * 2.8, headCenter.dy - u * 2.2),
      Offset(
        headCenter.dx - u * 3.8,
        headCenter.dy - u * (isAdult ? 6.5 : 4.8),
      ),
      u * (isAdult ? 3.4 : 2.6),
      species.baseColor,
      const Color(0xFF0F172A),
    );
    _paintRealisticEar(
      canvas,
      Offset(headCenter.dx + u * 2.8, headCenter.dy - u * 2.2),
      Offset(
        headCenter.dx + u * 3.8,
        headCenter.dy - u * (isAdult ? 6.5 : 4.8),
      ),
      u * (isAdult ? 3.4 : 2.6),
      species.baseColor,
      const Color(0xFF0F172A),
    );

    // Contoured Lynx Head
    final headBounds = Rect.fromCenter(
      center: headCenter,
      width: u * 9.5,
      height: u * 8.0,
    );
    final headPaint = _volumetricPaint(
      headBounds,
      species.baseColor,
      shadowColor: const Color(0xFF0F172A),
    );
    final headPath = _buildOrganicHead(
      headCenter,
      u * (isAdult ? 9.2 : 9.8),
      u * 7.6,
    );
    canvas.drawPath(headPath, headPaint);

    if (isAdult) {
      // Holographic Cyber Visor Brow for Adult
      final visorPath = Path()
        ..moveTo(headCenter.dx - u * 3.2, headCenter.dy - u * 1.2)
        ..lineTo(headCenter.dx + u * 3.2, headCenter.dy - u * 1.2)
        ..lineTo(headCenter.dx + u * 2.6, headCenter.dy + u * 0.4)
        ..lineTo(headCenter.dx - u * 2.6, headCenter.dy + u * 0.4)
        ..close();
      canvas.drawPath(visorPath, cyanPaint);
      canvas.drawPath(
        visorPath,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.4)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0,
      );
    }

    // Eyes
    _paintEye(
      canvas,
      Offset(headCenter.dx - u * 1.6, headCenter.dy - u * 0.4),
      u * 0.75,
      dark,
      white,
      isBlinking,
      isFierce: isAdult,
      isBaby: !isAdult,
    );
    _paintEye(
      canvas,
      Offset(headCenter.dx + u * 1.6, headCenter.dy - u * 0.4),
      u * 0.75,
      dark,
      white,
      isBlinking,
      isFierce: isAdult,
      isBaby: !isAdult,
    );

    // Sculpted Muzzle
    _paintRealisticMuzzle(
      canvas,
      Offset(headCenter.dx, headCenter.dy + u * 1.5),
      u * 3.6,
      u * 2.0,
      const Color(0xFF1E293B),
      noseColor: const Color(0xFF06B6D4),
    );

    // Realistic Paws with Neon Node Accent
    _paintRealisticPaw(
      canvas,
      Offset(center.dx - u * 2.2, center.dy + u * 6.2),
      u * 2.4,
      u * 1.8,
      species.baseColor,
      showClaws: true,
      clawColor: cyanPaint.color,
    );
    _paintRealisticPaw(
      canvas,
      Offset(center.dx + u * 2.2, center.dy + u * 6.2),
      u * 2.4,
      u * 1.8,
      species.baseColor,
      showClaws: true,
      clawColor: cyanPaint.color,
    );
  }

  // 6. Ember Wolf: Volcanic Flame Wolf (Contoured Anatomy, Flared Magma Mane, Realistic Muzzle & Ears)
  void _paintEmberWolf(
    Canvas canvas,
    Offset center,
    double u,
    Paint base,
    Paint sec,
    Paint white,
    Paint dark,
    bool isAdult,
  ) {
    final flamePaint = Paint()..color = const Color(0xFFEA580C);
    final goldFlame = Paint()..color = const Color(0xFFFBBF24);
    final headCenter = Offset(center.dx, center.dy - u * 1.8);
    final bodyBounds = Rect.fromCenter(
      center: Offset(center.dx, center.dy + u * 1.8),
      width: u * 8.5,
      height: u * 8.2,
    );
    final wolfPaint = _volumetricPaint(
      bodyBounds,
      species.baseColor,
      shadowColor: const Color(0xFF431407),
    );

    if (isAdult) {
      // Multi-Plume Blazing Flame Tail for Adult
      final flameSway = math.sin(animValue * 4 * math.pi) * u * 0.6;
      final tailPath = Path()
        ..moveTo(center.dx - u * 2.0, center.dy + u * 2.0)
        ..cubicTo(
          center.dx - u * 6.5,
          center.dy + u * 1.0,
          center.dx - u * 8.0,
          center.dy - u * 2.0 + flameSway,
          center.dx - u * 6.0,
          center.dy - u * 4.5 + flameSway,
        )
        ..lineTo(center.dx - u * 4.5, center.dy - u * 2.5)
        ..lineTo(center.dx - u * 5.5, center.dy - u * 0.5)
        ..close();
      canvas.drawPath(tailPath, flamePaint);
      canvas.drawCircle(
        Offset(center.dx - u * 5.5, center.dy - u * 2.5 + flameSway),
        u * 1.2,
        goldFlame,
      );

      // Flared Volumetric Magma Mane
      for (int dir in [-1, 1]) {
        final manePath = Path()
          ..moveTo(center.dx + dir * u * 2.5, center.dy - u * 3.0)
          ..lineTo(center.dx + dir * u * 6.4, center.dy - u * 1.5)
          ..lineTo(center.dx + dir * u * 4.2, center.dy)
          ..lineTo(center.dx + dir * u * 5.6, center.dy + u * 1.5)
          ..lineTo(center.dx + dir * u * 3.0, center.dy + u * 2.0)
          ..close();
        canvas.drawPath(manePath, flamePaint);
        canvas.drawPath(
          manePath,
          Paint()
            ..color = goldFlame.color.withValues(alpha: 0.4)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5,
        );
      }
    } else {
      final flameSway = math.sin(animValue * 3 * math.pi) * u * 0.4;
      final babyTail = Path()
        ..moveTo(center.dx - u * 2.0, center.dy + u * 2.2)
        ..cubicTo(
          center.dx - u * 4.5,
          center.dy + u * 1.8,
          center.dx - u * 5.5,
          center.dy + u * 0.2 + flameSway,
          center.dx - u * 4.5,
          center.dy - u * 1.5 + flameSway,
        )
        ..close();
      canvas.drawPath(babyTail, flamePaint);
      canvas.drawCircle(
        Offset(center.dx - u * 4.5, center.dy - u * 1.5 + flameSway),
        u * 0.8,
        goldFlame,
      );
    }

    // Contoured Wolf Torso
    final bodyPath = _buildOrganicTorso(
      Offset(center.dx, center.dy + u * 1.8),
      u * 8.2,
      u * 8.0,
    );
    canvas.drawPath(bodyPath, wolfPaint);

    // Realistic Wolf Ears
    _paintRealisticEar(
      canvas,
      Offset(headCenter.dx - u * 2.8, headCenter.dy - u * 2.2),
      Offset(
        headCenter.dx - u * 3.6,
        headCenter.dy - u * (isAdult ? 6.2 : 4.6),
      ),
      u * (isAdult ? 3.4 : 2.6),
      species.baseColor,
      const Color(0xFFF97316),
    );
    _paintRealisticEar(
      canvas,
      Offset(headCenter.dx + u * 2.8, headCenter.dy - u * 2.2),
      Offset(
        headCenter.dx + u * 3.6,
        headCenter.dy - u * (isAdult ? 6.2 : 4.6),
      ),
      u * (isAdult ? 3.4 : 2.6),
      species.baseColor,
      const Color(0xFFF97316),
    );

    // Contoured Wolf Cranium
    final headBounds = Rect.fromCenter(
      center: headCenter,
      width: u * 9.5,
      height: u * 8.0,
    );
    final headPaint = _volumetricPaint(
      headBounds,
      species.baseColor,
      shadowColor: const Color(0xFF431407),
    );
    final headPath = _buildOrganicHead(
      headCenter,
      u * (isAdult ? 9.2 : 9.8),
      u * 7.6,
    );
    canvas.drawPath(headPath, headPaint);

    if (isAdult) {
      // Forehead Magma Rune for Adult
      final runePath = Path()
        ..moveTo(headCenter.dx, headCenter.dy - u * 3.0)
        ..lineTo(headCenter.dx + u * 1.0, headCenter.dy - u * 1.6)
        ..lineTo(headCenter.dx, headCenter.dy - u * 0.6)
        ..lineTo(headCenter.dx - u * 1.0, headCenter.dy - u * 1.6)
        ..close();
      canvas.drawPath(runePath, goldFlame);
    }

    // Lifelike Anime Eyes
    _paintEye(
      canvas,
      Offset(headCenter.dx - u * 1.8, headCenter.dy - u * 0.4),
      u * 0.8,
      dark,
      white,
      isBlinking,
      isFierce: isAdult,
      isBaby: !isAdult,
    );
    _paintEye(
      canvas,
      Offset(headCenter.dx + u * 1.8, headCenter.dy - u * 0.4),
      u * 0.8,
      dark,
      white,
      isBlinking,
      isFierce: isAdult,
      isBaby: !isAdult,
    );

    // Realistic Wolf Snout & Muzzle
    _paintRealisticMuzzle(
      canvas,
      Offset(headCenter.dx, headCenter.dy + u * 1.4),
      u * 4.0,
      u * 2.4,
      const Color(0xFF451A03),
      noseColor: const Color(0xFF1C1917),
    );

    // Realistic Wolf Paws
    _paintRealisticPaw(
      canvas,
      Offset(center.dx - u * 2.4, center.dy + u * 6.2),
      u * 2.5,
      u * 1.9,
      species.baseColor,
      showClaws: true,
      clawColor: const Color(0xFF1C1917),
    );
    _paintRealisticPaw(
      canvas,
      Offset(center.dx + u * 2.4, center.dy + u * 6.2),
      u * 2.5,
      u * 1.9,
      species.baseColor,
      showClaws: true,
      clawColor: const Color(0xFF1C1917),
    );
  }

  // 7. Phantom Cat: Spectral Wraith Feline (Contoured Floating Body, Whispering Wisps, Volumetric Shading)
  void _paintPhantomCat(
    Canvas canvas,
    Offset center,
    double u,
    Paint base,
    Paint sec,
    Paint white,
    Paint dark,
    bool isAdult,
  ) {
    final floatY = math.sin(animValue * 2 * math.pi) * u * 0.9;
    final shiftedCenter = Offset(center.dx, center.dy + floatY);
    final headCenter = Offset(shiftedCenter.dx, shiftedCenter.dy - u * 1.8);
    final bodyBounds = Rect.fromCenter(
      center: shiftedCenter,
      width: u * 8.5,
      height: u * 8.0,
    );
    final ghostPaint = _volumetricPaint(
      bodyBounds,
      species.baseColor,
      shadowColor: const Color(0xFF2E1065),
    );

    if (isAdult) {
      // Twin Ethereal Spirit Tails Curving Upward like Smoke for Adult
      for (int dir in [-1, 1]) {
        final tailPath = Path()
          ..moveTo(shiftedCenter.dx + dir * u * 1.5, shiftedCenter.dy + u * 2.5)
          ..cubicTo(
            shiftedCenter.dx + dir * u * 5.5,
            shiftedCenter.dy + u * 2.0,
            shiftedCenter.dx + dir * u * 6.5,
            shiftedCenter.dy - u * 2.5,
            shiftedCenter.dx + dir * u * 4.0,
            shiftedCenter.dy - u * 4.5,
          )
          ..lineTo(shiftedCenter.dx + dir * u * 2.8, shiftedCenter.dy - u * 3.5)
          ..close();
        canvas.drawPath(tailPath, sec..style = PaintingStyle.fill);
      }

      // Orbiting Spirit Wisps for Adult
      for (int i = 0; i < 3; i++) {
        final orbAngle = (animValue * 2 * math.pi) + (i * 2 * math.pi / 3);
        final orbX = shiftedCenter.dx + math.cos(orbAngle) * u * 5.5;
        final orbY = shiftedCenter.dy + math.sin(orbAngle) * u * 3.0;
        canvas.drawCircle(Offset(orbX, orbY), u * 0.7, sec);
        canvas.drawCircle(
          Offset(orbX, orbY),
          u * 0.3,
          Paint()..color = Colors.white,
        );
      }
    } else {
      final babyTail = Path()
        ..moveTo(shiftedCenter.dx, shiftedCenter.dy + u * 2.5)
        ..cubicTo(
          shiftedCenter.dx - u * 3.0,
          shiftedCenter.dy + u * 3.5,
          shiftedCenter.dx - u * 4.5,
          shiftedCenter.dy + u * 2.0,
          shiftedCenter.dx - u * 3.5,
          shiftedCenter.dy + u * 0.5,
        )
        ..close();
      canvas.drawPath(babyTail, sec..style = PaintingStyle.fill);
    }

    // Ghostly Contoured Torso
    final bodyPath = _buildOrganicTorso(
      Offset(shiftedCenter.dx, shiftedCenter.dy + u * 1.5),
      u * 8.0,
      u * 7.5,
    );
    canvas.drawPath(bodyPath, ghostPaint);

    // Realistic Feline Ears with ethereal glow
    _paintRealisticEar(
      canvas,
      Offset(headCenter.dx - u * 2.6, headCenter.dy - u * 2.0),
      Offset(
        headCenter.dx - u * 3.6,
        headCenter.dy - u * (isAdult ? 6.2 : 4.6),
      ),
      u * (isAdult ? 3.2 : 2.5),
      species.baseColor,
      species.secondaryColor,
    );
    _paintRealisticEar(
      canvas,
      Offset(headCenter.dx + u * 2.6, headCenter.dy - u * 2.0),
      Offset(
        headCenter.dx + u * 3.6,
        headCenter.dy - u * (isAdult ? 6.2 : 4.6),
      ),
      u * (isAdult ? 3.2 : 2.5),
      species.baseColor,
      species.secondaryColor,
    );

    // Contoured Feline Head
    final headBounds = Rect.fromCenter(
      center: headCenter,
      width: u * 9.0,
      height: u * 7.5,
    );
    final headPaint = _volumetricPaint(
      headBounds,
      species.baseColor,
      shadowColor: const Color(0xFF2E1065),
    );
    final headPath = _buildOrganicHead(
      headCenter,
      u * (isAdult ? 8.8 : 9.5),
      u * 7.4,
    );
    canvas.drawPath(headPath, headPaint);

    // Forehead Soul Wisp
    final wisp = Path()
      ..moveTo(headCenter.dx, headCenter.dy - u * 3.2)
      ..quadraticBezierTo(
        headCenter.dx + u * 1.0,
        headCenter.dy - u * 1.8,
        headCenter.dx,
        headCenter.dy - u * 1.2,
      )
      ..quadraticBezierTo(
        headCenter.dx - u * 1.0,
        headCenter.dy - u * 1.8,
        headCenter.dx,
        headCenter.dy - u * 3.2,
      );
    canvas.drawPath(wisp, sec);

    // Glowing Violet Anime Eyes
    _paintEye(
      canvas,
      Offset(headCenter.dx - u * 1.8, headCenter.dy - u * 0.4),
      u * 0.85,
      dark,
      white,
      isBlinking,
      isFierce: isAdult,
      isBaby: !isAdult,
    );
    _paintEye(
      canvas,
      Offset(headCenter.dx + u * 1.8, headCenter.dy - u * 0.4),
      u * 0.85,
      dark,
      white,
      isBlinking,
      isFierce: isAdult,
      isBaby: !isAdult,
    );

    // Realistic Feline Muzzle
    _paintRealisticMuzzle(
      canvas,
      Offset(headCenter.dx, headCenter.dy + u * 1.4),
      u * 3.6,
      u * 2.0,
      species.secondaryColor.withValues(alpha: 0.3),
      noseColor: const Color(0xFF581C87),
    );
  }

  // 8. Forest Fox: Kitsune Flora Guardian (Tall Flame Ears, Forehead Jewel, Leaf Tails)
  void _paintForestFox(
    Canvas canvas,
    Offset center,
    double u,
    Paint base,
    Paint sec,
    Paint white,
    Paint dark,
    bool isAdult,
  ) {
    final headCenter = Offset(center.dx, center.dy - u * 1.6);

    // Upright bushy orange tail with prominent white tip
    final tailSway = math.sin(animValue * 2 * math.pi) * u * 0.4;
    final foxTail = Path()
      ..moveTo(center.dx - u * 2.0, center.dy + u * 2.2)
      ..cubicTo(
        center.dx - u * 4.8,
        center.dy + u * 1.6,
        center.dx - u * 6.6,
        center.dy - u * 1.0 + tailSway,
        center.dx - u * 5.2,
        center.dy - u * 3.4 + tailSway,
      )
      ..cubicTo(
        center.dx - u * 3.6,
        center.dy - u * 2.6 + tailSway,
        center.dx - u * 3.0,
        center.dy + u * 0.4,
        center.dx - u * 2.0,
        center.dy + u * 2.2,
      )
      ..close();
    canvas.drawPath(foxTail, base);
    final whiteTip = Path()
      ..moveTo(center.dx - u * 5.6, center.dy - u * 2.2 + tailSway)
      ..lineTo(center.dx - u * 5.2, center.dy - u * 3.4 + tailSway)
      ..lineTo(center.dx - u * 4.2, center.dy - u * 2.0 + tailSway)
      ..close();
    canvas.drawPath(whiteTip, white);

    // Body with volumetric lighting
    final bodyBounds = Rect.fromCenter(
      center: Offset(center.dx, center.dy + u * 1.8),
      width: u * 8.2,
      height: u * 8.0,
    );
    final bodyPath = _buildOrganicTorso(
      Offset(center.dx, center.dy + u * 1.8),
      u * 8.2,
      u * 8.0,
    );
    canvas.drawPath(bodyPath, _volumetricPaint(bodyBounds, species.baseColor));

    // Cream split-chest bib
    final chestPlume = Path()
      ..moveTo(center.dx - u * 1.8, center.dy - u * 0.2)
      ..cubicTo(
        center.dx - u * 2.0,
        center.dy + u * 1.2,
        center.dx,
        center.dy + u * 2.8,
        center.dx,
        center.dy + u * 2.8,
      )
      ..cubicTo(
        center.dx,
        center.dy + u * 2.8,
        center.dx + u * 2.0,
        center.dy + u * 1.2,
        center.dx + u * 1.8,
        center.dy - u * 0.2,
      )
      ..close();
    canvas.drawPath(
      chestPlume,
      Paint()..color = white.color.withValues(alpha: 0.95),
    );

    // Tall Pointed Fox Ears with black tips and inner depth
    for (int dir in [-1, 1]) {
      final earH = isAdult ? u * 7.2 : u * 5.6;
      _paintRealisticEar(
        canvas,
        Offset(headCenter.dx + dir * u * 1.8, headCenter.dy - u * 2.0),
        Offset(headCenter.dx + dir * u * 3.6, headCenter.dy - earH),
        u * 2.6,
        species.baseColor,
        species.secondaryColor,
      );
      // Tall pointed black tips
      final tipPath = Path()
        ..moveTo(headCenter.dx + dir * u * 2.8, headCenter.dy - earH + u * 1.8)
        ..lineTo(headCenter.dx + dir * u * 3.6, headCenter.dy - earH)
        ..lineTo(headCenter.dx + dir * u * 4.4, headCenter.dy - earH + u * 1.8)
        ..close();
      canvas.drawPath(tipPath, Paint()..color = const Color(0xFF0F172A));
    }

    // Angular Diamond/Triangular Fox Face
    final headBounds = Rect.fromCenter(
      center: headCenter,
      width: u * (isAdult ? 9.2 : 9.8),
      height: u * 7.6,
    );
    final headPath = _buildOrganicHead(
      headCenter,
      u * (isAdult ? 9.2 : 9.8),
      u * 7.6,
      cheekWidth: 1.06,
    );
    canvas.drawPath(headPath, _volumetricPaint(headBounds, species.baseColor));

    // Cream split-cheek fur markings
    for (int dir in [-1, 1]) {
      final cheekFur = Path()
        ..moveTo(headCenter.dx + dir * u * 1.6, headCenter.dy + u * 0.2)
        ..lineTo(headCenter.dx + dir * u * 4.4, headCenter.dy + u * 0.8)
        ..lineTo(headCenter.dx + dir * u * 2.2, headCenter.dy + u * 2.0)
        ..close();
      canvas.drawPath(cheekFur, Paint()..color = const Color(0xFFFAF7F2));
    }

    // Forehead Nature Leaf Jewel for Adult
    if (isAdult) {
      final jewelPath = Path()
        ..moveTo(headCenter.dx, headCenter.dy - u * 2.8)
        ..lineTo(headCenter.dx + u * 0.8, headCenter.dy - u * 1.8)
        ..lineTo(headCenter.dx, headCenter.dy - u * 0.8)
        ..lineTo(headCenter.dx - u * 0.8, headCenter.dy - u * 1.8)
        ..close();
      canvas.drawPath(jewelPath, sec);
    }

    // Eyes: sparkling lifelike eyes
    _paintEye(
      canvas,
      Offset(headCenter.dx - u * 1.8, headCenter.dy - u * 0.4),
      u * 0.8,
      dark,
      white,
      isBlinking,
      isFierce: isAdult,
      isBaby: !isAdult,
    );
    _paintEye(
      canvas,
      Offset(headCenter.dx + u * 1.8, headCenter.dy - u * 0.4),
      u * 0.8,
      dark,
      white,
      isBlinking,
      isFierce: isAdult,
      isBaby: !isAdult,
    );

    // Realistic Fox Muzzle with leather nose and specular gleam
    _paintRealisticMuzzle(
      canvas,
      Offset(headCenter.dx, headCenter.dy + u * 1.1),
      u * 3.0,
      u * 2.1,
      white.color,
      noseColor: const Color(0xFF0F172A),
    );

    // Slender Fox Limbs and Realistic Stocking Paws
    for (int dir in [-1, 1]) {
      // Graceful muscular hind thigh
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(center.dx + dir * u * 3.4, center.dy + u * 3.0),
          width: u * 2.8,
          height: u * 4.2,
        ),
        _volumetricPaint(
          Rect.fromCenter(
            center: Offset(center.dx + dir * u * 3.4, center.dy + u * 3.0),
            width: u * 2.8,
            height: u * 4.2,
          ),
          species.baseColor,
        ),
      );

      // Forelegs with dark kitsune stockings
      final legPath = Path()
        ..moveTo(center.dx + dir * u * 1.6, center.dy + u * 3.6)
        ..lineTo(center.dx + dir * u * 2.0, center.dy + u * 6.2)
        ..lineTo(center.dx + dir * u * 3.0, center.dy + u * 6.2)
        ..lineTo(center.dx + dir * u * 2.6, center.dy + u * 3.6)
        ..close();
      canvas.drawPath(legPath, Paint()..color = const Color(0xFF1E293B));

      // Realistic Dainty Paws with toe arches
      _paintRealisticPaw(
        canvas,
        Offset(center.dx + dir * u * 2.5, center.dy + u * 6.4),
        u * 2.0,
        u * 1.4,
        white.color,
      );
    }
  }

  // 9. Iron Bear: Armored Colossus (Stone Pauldrons, Runestone Chestplate, Runic Crest)
  void _paintIronBear(
    Canvas canvas,
    Offset center,
    double u,
    Paint base,
    Paint sec,
    Paint white,
    Paint dark,
    bool isAdult,
  ) {
    final stonePaint = Paint()..color = const Color(0xFF78716C);
    final goldRune = Paint()..color = const Color(0xFFF59E0B);
    final headCenter = Offset(center.dx, center.dy - u * 2.0);

    // Sturdy Heavy Torso with volumetric stone-fur gradient
    final bodyBounds = Rect.fromCenter(
      center: Offset(center.dx, center.dy + u * 1.8),
      width: u * (isAdult ? 10.5 : 9.5),
      height: u * 8.8,
    );
    final bodyPath = _buildOrganicTorso(
      Offset(center.dx, center.dy + u * 1.8),
      u * (isAdult ? 10.5 : 9.5),
      u * 8.8,
      shoulderSpread: 1.15,
      haunchSpread: 1.15,
    );
    canvas.drawPath(bodyPath, _volumetricPaint(bodyBounds, species.baseColor));

    // Light ash chest crescent
    final crescentPath = Path()
      ..moveTo(center.dx - u * 3.4, center.dy + u * 0.4)
      ..quadraticBezierTo(
        center.dx,
        center.dy + u * 3.4,
        center.dx + u * 3.4,
        center.dy + u * 0.4,
      )
      ..quadraticBezierTo(
        center.dx,
        center.dy + u * 1.8,
        center.dx - u * 3.4,
        center.dy + u * 0.4,
      )
      ..close();
    canvas.drawPath(
      crescentPath,
      Paint()..color = const Color(0xFFCBD5E1).withValues(alpha: 0.95),
    );

    // Wide-set round bear ears with soft inner ash fluff
    for (int dir in [-1, 1]) {
      _paintRealisticEar(
        canvas,
        Offset(headCenter.dx + dir * u * 2.8, headCenter.dy - u * 2.0),
        Offset(headCenter.dx + dir * u * 4.4, headCenter.dy - u * 4.6),
        u * 3.4,
        species.baseColor,
        const Color(0xFF94A3B8),
        rounded: true,
      );
    }

    // Realistic Broad Ursine Head
    final headBounds = Rect.fromCenter(
      center: headCenter,
      width: u * (isAdult ? 10.4 : 10.8),
      height: u * 8.2,
    );
    final headPath = _buildOrganicHead(
      headCenter,
      u * (isAdult ? 10.4 : 10.8),
      u * 8.2,
      cheekWidth: 1.25,
    );
    canvas.drawPath(headPath, _volumetricPaint(headBounds, species.baseColor));

    // Lifelike Eyes
    _paintEye(
      canvas,
      Offset(headCenter.dx - u * 2.0, headCenter.dy - u * 0.6),
      u * 0.75,
      dark,
      white,
      isBlinking,
      isFierce: isAdult,
      isBaby: !isAdult,
    );
    _paintEye(
      canvas,
      Offset(headCenter.dx + u * 2.0, headCenter.dy - u * 0.6),
      u * 0.75,
      dark,
      white,
      isBlinking,
      isFierce: isAdult,
      isBaby: !isAdult,
    );

    // Broad Square-Rounded Bear Muzzle
    _paintRealisticMuzzle(
      canvas,
      Offset(headCenter.dx, headCenter.dy + u * 1.3),
      u * 4.4,
      u * 2.8,
      const Color(0xFFCBD5E1),
      noseColor: const Color(0xFF0F172A),
    );

    // Bear Limbs & Realistic Paws
    for (int dir in [-1, 1]) {
      // Thigh plates / haunches
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(center.dx + dir * u * 4.4, center.dy + u * 3.5),
          width: u * 3.6,
          height: u * 4.8,
        ),
        _volumetricPaint(
          Rect.fromCenter(
            center: Offset(center.dx + dir * u * 4.4, center.dy + u * 3.5),
            width: u * 3.6,
            height: u * 4.8,
          ),
          species.baseColor,
        ),
      );

      // Forelegs
      final legPath = Path()
        ..moveTo(center.dx + dir * u * 1.8, center.dy + u * 3.5)
        ..lineTo(center.dx + dir * u * 1.6, center.dy + u * 6.2)
        ..lineTo(center.dx + dir * u * 3.8, center.dy + u * 6.2)
        ..lineTo(center.dx + dir * u * 3.4, center.dy + u * 3.5)
        ..close();
      canvas.drawPath(legPath, base);

      // Realistic Bear Paws with heavy claws
      _paintRealisticPaw(
        canvas,
        Offset(center.dx + dir * u * 2.7, center.dy + u * 6.5),
        u * 3.2,
        u * 2.0,
        isAdult ? stonePaint.color : sec.color,
        showClaws: isAdult,
        clawColor: goldRune.color,
      );
    }
  }

  void _drawRosette(Canvas canvas, Offset c, double radius, Paint paint) {
    for (int i = 0; i < 4; i++) {
      final angle = i * (2 * math.pi / 4);
      final px = c.dx + math.cos(angle) * radius;
      final py = c.dy + math.sin(angle) * radius;
      canvas.drawCircle(Offset(px, py), radius * 0.36, paint);
    }
  }

  // 10. Snow Leopard: Crystalline Frost Stalker (Ice Spikes, Frost Mask, Blizzard Tail)
  void _paintSnowLeopard(
    Canvas canvas,
    Offset center,
    double u,
    Paint base,
    Paint sec,
    Paint white,
    Paint dark,
    bool isAdult,
  ) {
    final icePaint = Paint()..color = const Color(0xFF7DD3FC);
    final rosettePaint = Paint()..color = const Color(0xFF334155);
    final headCenter = Offset(center.dx, center.dy - u * 1.8);

    // Long curling spotted tail
    final tailSway = math.sin(animValue * 2 * math.pi) * u * 0.4;
    final leopardTail = Path()
      ..moveTo(center.dx - u * 2.2, center.dy + u * 2.2)
      ..cubicTo(
        center.dx - u * 5.5,
        center.dy + u * 1.8,
        center.dx - u * 7.5,
        center.dy - u * 0.5 + tailSway,
        center.dx - u * 6.5,
        center.dy - u * 3.5 + tailSway,
      )
      ..cubicTo(
        center.dx - u * 5.0,
        center.dy - u * 4.5 + tailSway,
        center.dx - u * 4.0,
        center.dy - u * 2.5 + tailSway,
        center.dx - u * 4.6,
        center.dy - u * 1.5 + tailSway,
      )
      ..close();
    canvas.drawPath(leopardTail, base);
    _drawRosette(
      canvas,
      Offset(center.dx - u * 4.8, center.dy + u * 1.2),
      u * 0.45,
      rosettePaint,
    );
    _drawRosette(
      canvas,
      Offset(center.dx - u * 6.5, center.dy - u * 1.2 + tailSway),
      u * 0.45,
      rosettePaint,
    );

    // Realistic Feline Torso with volumetric glacial sheen
    final bodyBounds = Rect.fromCenter(
      center: Offset(center.dx, center.dy + u * 1.8),
      width: u * 8.8,
      height: u * 8.2,
    );
    final bodyPath = _buildOrganicTorso(
      Offset(center.dx, center.dy + u * 1.8),
      u * 8.8,
      u * 8.2,
    );
    canvas.drawPath(bodyPath, _volumetricPaint(bodyBounds, species.baseColor));

    // Frost Diamond on Chest
    final chestDiamond = Path()
      ..moveTo(center.dx, center.dy + u * 0.5)
      ..lineTo(center.dx + u * 1.6, center.dy + u * 2.0)
      ..lineTo(center.dx, center.dy + u * 3.5)
      ..lineTo(center.dx - u * 1.6, center.dy + u * 2.0)
      ..close();
    canvas.drawPath(chestDiamond, icePaint);

    // Small rounded feline ears with soft white inner fluff
    for (int dir in [-1, 1]) {
      _paintRealisticEar(
        canvas,
        Offset(headCenter.dx + dir * u * 2.2, headCenter.dy - u * 2.0),
        Offset(headCenter.dx + dir * u * 3.6, headCenter.dy - u * 4.4),
        u * 2.6,
        species.baseColor,
        white.color,
        rounded: true,
      );
    }

    // Realistic Contoured Feline Head
    final headBounds = Rect.fromCenter(
      center: headCenter,
      width: u * (isAdult ? 9.8 : 10.4),
      height: u * 8.0,
    );
    final headPath = _buildOrganicHead(
      headCenter,
      u * (isAdult ? 9.8 : 10.4),
      u * 8.0,
      cheekWidth: 1.18,
    );
    canvas.drawPath(headPath, _volumetricPaint(headBounds, species.baseColor));

    // Dark open-ring rosette spots on forehead and cheeks
    _drawRosette(
      canvas,
      Offset(headCenter.dx, headCenter.dy - u * 1.6),
      u * 0.52,
      rosettePaint,
    );
    for (int dir in [-1, 1]) {
      _drawRosette(
        canvas,
        Offset(headCenter.dx + dir * u * 3.0, headCenter.dy + u * 0.4),
        u * 0.48,
        rosettePaint,
      );
      _drawRosette(
        canvas,
        Offset(center.dx + dir * u * 2.4, center.dy + u * 1.6),
        u * 0.56,
        rosettePaint,
      );
    }

    // Realistic Feline Muzzle with leather nose
    _paintRealisticMuzzle(
      canvas,
      Offset(headCenter.dx, headCenter.dy + u * 1.0),
      u * 3.2,
      u * 2.2,
      white.color,
      noseColor: const Color(0xFF1E293B),
    );

    // Lifelike Eyes
    _paintEye(
      canvas,
      Offset(headCenter.dx - u * 1.8, headCenter.dy - u * 0.4),
      u * 0.8,
      dark,
      white,
      isBlinking,
      isFierce: isAdult,
      isBaby: !isAdult,
    );
    _paintEye(
      canvas,
      Offset(headCenter.dx + u * 1.8, headCenter.dy - u * 0.4),
      u * 0.8,
      dark,
      white,
      isBlinking,
      isFierce: isAdult,
      isBaby: !isAdult,
    );

    // Powerful Frost Stalker Limbs & Claws
    for (int dir in [-1, 1]) {
      // Hind thigh with rosette spot
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(center.dx + dir * u * 3.8, center.dy + u * 3.4),
          width: u * 3.2,
          height: u * 4.4,
        ),
        _volumetricPaint(
          Rect.fromCenter(
            center: Offset(center.dx + dir * u * 3.8, center.dy + u * 3.4),
            width: u * 3.2,
            height: u * 4.4,
          ),
          species.baseColor,
        ),
      );
      canvas.drawCircle(
        Offset(center.dx + dir * u * 3.8, center.dy + u * 3.4),
        u * 0.7,
        sec,
      );

      // Forelegs
      final legPath = Path()
        ..moveTo(center.dx + dir * u * 1.8, center.dy + u * 3.6)
        ..lineTo(center.dx + dir * u * 2.2, center.dy + u * 6.2)
        ..lineTo(center.dx + dir * u * 3.4, center.dy + u * 6.2)
        ..lineTo(center.dx + dir * u * 2.8, center.dy + u * 3.6)
        ..close();
      canvas.drawPath(legPath, base);

      // Realistic Padded Frost Paws with claws
      _paintRealisticPaw(
        canvas,
        Offset(center.dx + dir * u * 2.8, center.dy + u * 6.4),
        u * 2.4,
        u * 1.6,
        white.color,
        showClaws: isAdult,
        clawColor: icePaint.color,
      );
    }
  }

  // 11. Red Panda: Tribal Runic Familiar (Flame-Tipped Ears, Bandit Mask Flames, Ring Energy Tail)
  void _paintRedPanda(
    Canvas canvas,
    Offset center,
    double u,
    Paint base,
    Paint sec,
    Paint white,
    Paint dark,
    bool isAdult,
  ) {
    final headCenter = Offset(center.dx, center.dy - u * 1.8);

    // Thick Fluffy Banded Rust-and-Cream Tail
    final tailCenter = Offset(center.dx - u * 4.6, center.dy + u * 1.5);
    final tailRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: tailCenter, width: u * 4.5, height: u * 7.5),
      Radius.circular(u * 2.2),
    );
    canvas.drawRRect(tailRect, base);
    // Cream bands across the rust tail
    for (int i = -1; i <= 1; i++) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            tailCenter.dx - u * 2.2,
            tailCenter.dy + (i * u * 2.0),
            u * 4.4,
            u * 1.1,
          ),
          Radius.circular(u * 0.5),
        ),
        Paint()..color = const Color(0xFFFBF8F2),
      );
    }

    // Torso
    // Torso with volumetric lighting
    final bodyBounds = Rect.fromCenter(
      center: Offset(center.dx, center.dy + u * 1.8),
      width: u * 8.6,
      height: u * 8.2,
    );
    final bodyPath = _buildOrganicTorso(
      Offset(center.dx, center.dy + u * 1.8),
      u * 8.6,
      u * 8.2,
    );
    canvas.drawPath(bodyPath, _volumetricPaint(bodyBounds, species.baseColor));

    // Realistic Cream Chest Plume
    final chestPlume = Path()
      ..moveTo(center.dx - u * 2.2, center.dy)
      ..cubicTo(
        center.dx - u * 2.5,
        center.dy + u * 1.5,
        center.dx,
        center.dy + u * 3.6,
        center.dx,
        center.dy + u * 3.6,
      )
      ..cubicTo(
        center.dx,
        center.dy + u * 3.6,
        center.dx + u * 2.5,
        center.dy + u * 1.5,
        center.dx + u * 2.2,
        center.dy,
      )
      ..close();
    canvas.drawPath(
      chestPlume,
      Paint()..color = white.color.withValues(alpha: 0.95),
    );

    // Realistic Rounded Panda Ears with white inner fur fluff
    for (int dir in [-1, 1]) {
      final earH = isAdult ? u * 6.0 : u * 4.6;
      _paintRealisticEar(
        canvas,
        Offset(headCenter.dx + dir * u * 2.0, headCenter.dy - u * 2.0),
        Offset(headCenter.dx + dir * u * 3.8, headCenter.dy - earH),
        u * 2.8,
        species.baseColor,
        white.color,
        rounded: true,
      );
    }

    // Realistic Organic Red Panda Head with wide fluffy cheeks
    final headBounds = Rect.fromCenter(
      center: headCenter,
      width: u * 10.8,
      height: u * 8.2,
    );
    final headPath = _buildOrganicHead(
      headCenter,
      u * 10.8,
      u * 8.2,
      cheekWidth: 1.34,
    );
    canvas.drawPath(headPath, _volumetricPaint(headBounds, species.baseColor));

    // Realistic Cheek & Eyebrow Markings
    for (int dir in [-1, 1]) {
      // White teardrop eyebrow patch
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(
            headCenter.dx + dir * u * 1.6,
            headCenter.dy - u * 1.6,
          ),
          width: u * 1.3,
          height: u * 0.9,
        ),
        Paint()..color = white.color.withValues(alpha: 0.9),
      );
      // Soft white cheek crest
      final cheekMark = Path()
        ..moveTo(headCenter.dx + dir * u * 2.5, headCenter.dy + u * 0.2)
        ..quadraticBezierTo(
          headCenter.dx + dir * u * 4.6,
          headCenter.dy + u * 0.8,
          headCenter.dx + dir * u * 3.4,
          headCenter.dy + u * 2.0,
        )
        ..close();
      canvas.drawPath(
        cheekMark,
        Paint()..color = white.color.withValues(alpha: 0.9),
      );
      // Dark reddish-brown tear stripes from inner eye down to muzzle
      final tearStripe = Path()
        ..moveTo(headCenter.dx + dir * u * 1.3, headCenter.dy + u * 0.2)
        ..lineTo(headCenter.dx + dir * u * 1.8, headCenter.dy + u * 1.6)
        ..lineTo(headCenter.dx + dir * u * 1.2, headCenter.dy + u * 1.6)
        ..close();
      canvas.drawPath(tearStripe, Paint()..color = const Color(0xFF7C2D12));
    }

    // Eyes: sparkling lifelike eyes
    _paintEye(
      canvas,
      Offset(headCenter.dx - u * 1.8, headCenter.dy - u * 0.3),
      u * 0.8,
      dark,
      white,
      isBlinking,
      isFierce: isAdult,
      isBaby: !isAdult,
    );
    _paintEye(
      canvas,
      Offset(headCenter.dx + u * 1.8, headCenter.dy - u * 0.3),
      u * 0.8,
      dark,
      white,
      isBlinking,
      isFierce: isAdult,
      isBaby: !isAdult,
    );

    // Realistic Red Panda Muzzle with leather nose
    _paintRealisticMuzzle(
      canvas,
      Offset(headCenter.dx, headCenter.dy + u * 1.1),
      u * 3.2,
      u * 2.2,
      white.color,
      noseColor: const Color(0xFF1C1917),
    );

    // Sturdy Rounded Limbs & Realistic Paws
    for (int dir in [-1, 1]) {
      // Muscular hind thigh
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(center.dx + dir * u * 3.6, center.dy + u * 3.2),
          width: u * 3.2,
          height: u * 4.2,
        ),
        _volumetricPaint(
          Rect.fromCenter(
            center: Offset(center.dx + dir * u * 3.6, center.dy + u * 3.2),
            width: u * 3.2,
            height: u * 4.2,
          ),
          species.baseColor,
        ),
      );

      // Dark forelegs
      final legPath = Path()
        ..moveTo(center.dx + dir * u * 1.6, center.dy + u * 3.6)
        ..lineTo(center.dx + dir * u * 2.0, center.dy + u * 6.2)
        ..lineTo(center.dx + dir * u * 3.2, center.dy + u * 6.2)
        ..lineTo(center.dx + dir * u * 2.8, center.dy + u * 3.6)
        ..close();
      canvas.drawPath(legPath, Paint()..color = const Color(0xFF292524));

      // Realistic Rounded Paws
      _paintRealisticPaw(
        canvas,
        Offset(center.dx + dir * u * 2.6, center.dy + u * 6.4),
        u * 2.4,
        u * 1.6,
        const Color(0xFF1C1917),
      );
    }
  }

  void _paintAscended(Canvas canvas, Size size, Offset center, double unit) {
    // Mastery is a shape change, not a pile of unrelated magical effects.
    // Keep one restrained species-coloured frame so the stage still reads
    // clearly without hiding the silhouette underneath.
    final framePaint = Paint()
      ..color = species.secondaryColor.withValues(alpha: 0.30)
      ..style = PaintingStyle.stroke
      ..strokeWidth = unit * 0.28;
    final frameRect = Rect.fromCenter(
      center: Offset(center.dx, center.dy + unit * 0.5),
      width: unit * 17.0,
      height: unit * 15.0,
    );
    canvas.drawArc(
      frameRect,
      math.pi * 1.12,
      math.pi * 0.76,
      false,
      framePaint,
    );
    canvas.drawArc(
      frameRect,
      math.pi * 0.12,
      math.pi * 0.76,
      false,
      framePaint,
    );

    _paintCreature(canvas, size, center, unit, scale: 1.0, isAdult: true);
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

  @override
  bool shouldRepaint(covariant PetPainter oldDelegate) {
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
