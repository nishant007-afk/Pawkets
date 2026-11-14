import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../models/pet.dart';
import '../../core/constants/game_constants.dart';

class PetCanvas extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _CompanionPainter(
          pet: pet,
          isFeeding: isFeeding,
          isEvolving: isEvolving,
          isDark: isDark,
        ),
      ),
    );
  }
}

class _CompanionPainter extends CustomPainter {
  final Pet pet;
  final bool isFeeding;
  final bool isEvolving;
  final bool isDark;

  _CompanionPainter({
    required this.pet,
    required this.isFeeding,
    required this.isEvolving,
    required this.isDark,
  });

  PetStage get stage => pet.petStage;
  PetSpecies get species => pet.species;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    _drawProgressRing(canvas, size, c);
    switch (stage) {
      case PetStage.egg:
        _drawNest(canvas, size, c);
        _drawSpeciesEgg(canvas, size, c, hatched: false);
        _drawNestFront(canvas, size, c);
        break;
      case PetStage.hatchling:
        _drawNest(canvas, size, c);
        _drawHatchling(canvas, size, c);
        _drawNestFront(canvas, size, c);
        break;
      case PetStage.juvenile:
        _drawGround(canvas, size, c);
        _drawCreature(canvas, size, c, awakened: false);
        break;
      case PetStage.awakened:
        _drawGround(canvas, size, c, glow: true);
        _drawCreature(canvas, size, c, awakened: true);
        _drawAwakenedAura(canvas, size, c);
        break;
    }
  }

  void _drawProgressRing(Canvas canvas, Size size, Offset c) {
    final rect = Rect.fromCircle(center: c, radius: size.width * 0.455);
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.028
      ..color = isDark ? const Color(0xFF23312A) : const Color(0xFFE2DFD7);
    canvas.drawArc(rect, -math.pi / 2, math.pi * 2, false, track);
    final prog = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = size.width * 0.03
      ..color = const Color(0xFF58B37C);
    canvas.drawArc(
      rect,
      -math.pi / 2,
      math.pi * 2 * pet.progressToNextLevel.clamp(0.0, 1.0),
      false,
      prog,
    );
  }

  // --- palettes per species ---
  _Pal get pal {
    switch (species) {
      case PetSpecies.redPanda:
        return const _Pal(
          coat: Color(0xFFC85A32),
          coatDark: Color(0xFF8E3B22),
          coatLight: Color(0xFFE39A74),
          cream: Color(0xFFF7EDE2),
          accent: Color(0xFF2B1B17),
          eye: Color(0xFF2B1B17),
          eggShell: Color(0xFFC85A32),
          eggAlt: Color(0xFFF7EDE2),
          eggMark: Color(0xFFB87333),
        );
      case PetSpecies.forestFox:
        return const _Pal(
          coat: Color(0xFFE07A2E),
          coatDark: Color(0xFFB85A1C),
          coatLight: Color(0xFFF0A45A),
          cream: Color(0xFFFAF3EB),
          accent: Color(0xFF2B2118),
          eye: Color(0xFF2B2118),
          eggShell: Color(0xFFE3A338),
          eggAlt: Color(0xFFF7E8C8),
          eggMark: Color(0xFF9C5A24),
        );
      case PetSpecies.snowLeopard:
        return const _Pal(
          coat: Color(0xFFC5D1D8),
          coatDark: Color(0xFF8FA1AC),
          coatLight: Color(0xFFE6EEF3),
          cream: Color(0xFFF8FAFC),
          accent: Color(0xFF37474F),
          eye: Color(0xFF2D3A42),
          eggShell: Color(0xFFA8C3D4),
          eggAlt: Color(0xFFEAF6FF),
          eggMark: Color(0xFF4E6472),
        );
      case PetSpecies.ironBear:
        return const _Pal(
          coat: Color(0xFF4F5D65),
          coatDark: Color(0xFF39454C),
          coatLight: Color(0xFF7A8A94),
          cream: Color(0xFFCFD8DC),
          accent: Color(0xFF2E3940),
          eye: Color(0xFF8B5E34),
          eggShell: Color(0xFF56656E),
          eggAlt: Color(0xFF8FA0AA),
          eggMark: Color(0xFF3E4A52),
        );
    }
  }

  void _drawNest(Canvas canvas, Size size, Offset c) {
    final w = size.width;
    final baseY = c.dy + w * 0.23;
    final cx = c.dx;
    final back = Paint()..color = const Color(0xFF8B5A2B);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, baseY),
        width: w * 0.54,
        height: w * 0.15,
      ),
      back,
    );
    final twig = Paint()
      ..color = const Color(0xFFA66A35)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = w * 0.02;
    for (int i = -3; i <= 3; i++) {
      final x = cx + i * w * 0.07;
      canvas.drawArc(
        Rect.fromCenter(
          center: Offset(x, baseY),
          width: w * 0.12,
          height: w * 0.08,
        ),
        math.pi,
        math.pi,
        false,
        twig,
      );
    }
    final moss = Paint()..color = const Color(0xFF6FA65B);
    for (final dx in [-0.18, -0.06, 0.06, 0.18]) {
      canvas.drawCircle(Offset(cx + dx * w, baseY - w * 0.005), w * 0.03, moss);
    }
  }

  void _drawNestFront(Canvas canvas, Size size, Offset c) {
    final w = size.width;
    final baseY = c.dy + w * 0.23;
    final cx = c.dx;
    final rim = Paint()
      ..color = const Color(0xFF7A4E2D)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = w * 0.032;
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(cx, baseY - w * 0.01),
        width: w * 0.52,
        height: w * 0.17,
      ),
      0.12 * math.pi,
      0.76 * math.pi,
      false,
      rim,
    );
  }

  void _drawSpeciesEgg(
    Canvas canvas,
    Size size,
    Offset c, {
    required bool hatched,
  }) {
    final w = size.width;
    final p = pal;
    final eggCenter = Offset(c.dx, c.dy + w * 0.05);
    final eggRect = Rect.fromCenter(
      center: eggCenter,
      width: w * 0.36,
      height: w * 0.46,
    );
    final rrect = RRect.fromRectAndRadius(
      eggRect,
      Radius.elliptical(w * 0.18, w * 0.23),
    );
    final base = Paint()..color = p.eggShell;
    canvas.drawRRect(rrect, base);

    canvas.save();
    canvas.clipRRect(rrect);
    // species-specific markings
    switch (species) {
      case PetSpecies.redPanda:
        final band = Paint()..color = p.eggAlt.withValues(alpha: 0.9);
        for (int i = 0; i < 3; i++) {
          final y = eggRect.top + eggRect.height * (0.32 + i * 0.18);
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(eggRect.left - 4, y, eggRect.width + 8, w * 0.045),
              Radius.circular(20),
            ),
            band,
          );
        }
        final speck = Paint()..color = p.eggMark.withValues(alpha: 0.55);
        for (final o in [
          Offset(-0.1, -0.08),
          Offset(0.12, 0.02),
          Offset(-0.06, 0.16),
          Offset(0.08, -0.18),
        ]) {
          canvas.drawCircle(
            eggRect.center + Offset(o.dx * w, o.dy * w),
            w * 0.012,
            speck,
          );
        }
        break;
      case PetSpecies.forestFox:
        final leafP = Paint()..color = p.eggAlt.withValues(alpha: 0.45);
        _leaf(
          canvas,
          eggRect.center.translate(-w * 0.04, -w * 0.02),
          w * 0.055,
          -0.5,
          leafP,
        );
        _leaf(
          canvas,
          eggRect.center.translate(w * 0.05, w * 0.08),
          w * 0.05,
          0.7,
          leafP,
        );
        final vein = Paint()
          ..color = p.eggMark.withValues(alpha: 0.5)
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.01;
        canvas.drawLine(
          Offset(eggRect.center.dx, eggRect.top + w * 0.03),
          Offset(eggRect.center.dx, eggRect.bottom - w * 0.05),
          vein,
        );
        canvas.drawCircle(
          Offset(eggRect.center.dx, eggRect.top + w * 0.06),
          w * 0.02,
          Paint()..color = p.eggMark.withValues(alpha: 0.5),
        );
        break;
      case PetSpecies.snowLeopard:
        final spot = Paint()
          ..color = p.eggMark.withValues(alpha: 0.55)
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.013;
        for (final o in [
          Offset(-0.09, -0.1),
          Offset(0.1, -0.03),
          Offset(-0.05, 0.07),
          Offset(0.08, 0.15),
          Offset(0.0, -0.2),
        ]) {
          canvas.drawCircle(
            eggRect.center + Offset(o.dx * w, o.dy * w),
            w * 0.024,
            spot,
          );
        }
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(
              eggRect.left + eggRect.width * 0.3,
              eggRect.top + eggRect.height * 0.2,
            ),
            width: eggRect.width * 0.18,
            height: eggRect.height * 0.1,
          ),
          Paint()..color = Colors.white.withValues(alpha: 0.2),
        );
        break;
      case PetSpecies.ironBear:
        final ridge = Paint()
          ..color = p.eggAlt.withValues(alpha: 0.35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.014
          ..strokeCap = StrokeCap.round;
        for (int i = 0; i < 4; i++) {
          final y = eggRect.top + eggRect.height * (0.28 + i * 0.16);
          canvas.drawLine(
            Offset(eggRect.left + w * 0.05, y),
            Offset(eggRect.right - w * 0.05, y),
            ridge,
          );
        }
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: eggRect.center.translate(0, -w * 0.02),
              width: w * 0.12,
              height: w * 0.1,
            ),
            Radius.circular(4),
          ),
          Paint()..color = p.eggAlt.withValues(alpha: 0.25),
        );
        _leaf(
          canvas,
          Offset(eggRect.right - w * 0.08, eggRect.bottom - w * 0.12),
          w * 0.03,
          0.8,
          Paint()..color = const Color(0xFF6FA65B).withValues(alpha: 0.5),
        );
        break;
    }
    // highlight
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(
          eggRect.left + eggRect.width * 0.33,
          eggRect.top + eggRect.height * 0.22,
        ),
        width: eggRect.width * 0.16,
        height: eggRect.height * 0.22,
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.18),
    );
    canvas.restore();
  }

  void _drawHatchling(Canvas canvas, Size size, Offset c) {
    final w = size.width;
    final p = pal;
    final eggCenter = Offset(c.dx, c.dy + w * 0.06);
    final eggRect = Rect.fromCenter(
      center: eggCenter,
      width: w * 0.38,
      height: w * 0.46,
    );
    final rrect = RRect.fromRectAndRadius(
      eggRect,
      Radius.elliptical(w * 0.19, w * 0.23),
    );

    // bottom shell half
    canvas.save();
    canvas.clipRect(
      Rect.fromLTRB(
        eggRect.left - 10,
        eggRect.center.dy + w * 0.02,
        eggRect.right + 10,
        eggRect.bottom + 10,
      ),
    );
    _drawSpeciesEgg(canvas, size, c, hatched: true);
    canvas.restore();

    // jagged crack rim
    final crack = Paint()
      ..color = p.eggShell
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.024
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final zig = Path()
      ..moveTo(eggRect.left + w * 0.04, eggRect.center.dy + w * 0.02);
    for (final pt in [
      Offset(0.12, -0.035),
      Offset(0.22, 0.03),
      Offset(0.34, -0.03),
      Offset(0.46, 0.028),
      Offset(0.58, -0.03),
      Offset(0.7, 0.02),
      Offset(0.82, -0.02),
    ]) {
      zig.lineTo(
        eggRect.left + eggRect.width * pt.dx,
        eggRect.center.dy + w * pt.dy,
      );
    }
    zig.lineTo(eggRect.right - w * 0.04, eggRect.center.dy + w * 0.01);
    canvas.drawPath(zig, crack);

    // baby head peeking (big head ~65%)
    final headC = Offset(c.dx, eggRect.top + eggRect.height * 0.28);
    _drawHead(canvas, size, headC, scale: 0.62, bigEyes: true, showBody: false);

    // tiny shell hat piece on ear
    final hat = Path()
      ..moveTo(headC.dx - w * 0.1, headC.dy - w * 0.16)
      ..lineTo(headC.dx - w * 0.04, headC.dy - w * 0.22)
      ..lineTo(headC.dx + w * 0.0, headC.dy - w * 0.15)
      ..close();
    canvas.drawPath(hat, Paint()..color = p.eggShell);
    canvas.drawPath(hat, Paint()..color = p.eggAlt.withValues(alpha: 0.4));

    // paws holding rim
    for (final sgn in [-1.0, 1.0]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(c.dx + sgn * w * 0.11, eggRect.center.dy + w * 0.01),
            width: w * 0.06,
            height: w * 0.045,
          ),
          Radius.circular(w * 0.022),
        ),
        Paint()..color = p.cream,
      );
    }
  }

  void _drawGround(Canvas canvas, Size size, Offset c, {bool glow = false}) {
    final w = size.width;
    final baseY = c.dy + w * 0.32;
    final meadow = Paint()
      ..color = isDark ? const Color(0xFF2C4A38) : const Color(0xFFC9E6BC);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(c.dx, baseY),
        width: w * 0.64,
        height: w * 0.18,
      ),
      meadow,
    );
    if (glow) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(c.dx, baseY - w * 0.02),
          width: w * 0.5,
          height: w * 0.12,
        ),
        Paint()..color = const Color(0xFF58B37C).withValues(alpha: 0.14),
      );
    }
  }

  void _drawCreature(
    Canvas canvas,
    Size size,
    Offset c, {
    required bool awakened,
  }) {
    final w = size.width;
    final p = pal;
    final scale = awakened ? 1.08 : 0.95;
    final bodyC = Offset(c.dx, c.dy + w * 0.1 * scale);

    _drawTail(canvas, size, bodyC, scale, awakened: awakened);
    _drawBody(canvas, size, bodyC, scale, awakened: awakened);
    _drawHead(
      canvas,
      size,
      Offset(c.dx, c.dy - w * 0.07 * scale),
      scale: 0.78 * scale,
      bigEyes: false,
      awakened: awakened,
    );
  }

  void _drawTail(
    Canvas canvas,
    Size size,
    Offset bodyC,
    double scale, {
    bool awakened = false,
  }) {
    final w = size.width;
    final s = w * scale;
    final p = pal;
    switch (species) {
      case PetSpecies.redPanda:
        final path = Path()
          ..moveTo(bodyC.dx + s * 0.14, bodyC.dy)
          ..cubicTo(
            bodyC.dx + s * 0.38,
            bodyC.dy - s * 0.02,
            bodyC.dx + s * 0.34,
            bodyC.dy - s * 0.28,
            bodyC.dx + s * 0.22,
            bodyC.dy - s * 0.34,
          );
        canvas.drawPath(
          path,
          Paint()
            ..color = p.coat
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeWidth = s * 0.1,
        );
        for (double t in [0.18, 0.38, 0.58, 0.78]) {
          final off = Offset(
            bodyC.dx + s * (0.18 + t * 0.08),
            bodyC.dy - s * (0.04 + t * 0.26),
          );
          canvas.drawCircle(
            off,
            s * 0.03,
            Paint()..color = p.cream.withValues(alpha: 0.95),
          );
        }
        break;
      case PetSpecies.forestFox:
        final path = Path()
          ..moveTo(bodyC.dx + s * 0.13, bodyC.dy + s * 0.02)
          ..cubicTo(
            bodyC.dx + s * 0.4,
            bodyC.dy + s * 0.06,
            bodyC.dx + s * 0.36,
            bodyC.dy - s * 0.18,
            bodyC.dx + s * 0.24,
            bodyC.dy - s * 0.26,
          );
        canvas.drawPath(
          path,
          Paint()
            ..color = p.coat
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeWidth = s * 0.11,
        );
        canvas.drawCircle(
          Offset(bodyC.dx + s * 0.24, bodyC.dy - s * 0.27),
          s * 0.05,
          Paint()..color = p.cream,
        );
        break;
      case PetSpecies.snowLeopard:
        final path = Path()
          ..moveTo(bodyC.dx + s * 0.12, bodyC.dy + s * 0.03)
          ..cubicTo(
            bodyC.dx + s * 0.42,
            bodyC.dy + s * 0.16,
            bodyC.dx + s * 0.38,
            bodyC.dy - s * 0.1,
            bodyC.dx + s * 0.22,
            bodyC.dy - s * 0.18,
          );
        canvas.drawPath(
          path,
          Paint()
            ..color = p.coat
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeWidth = s * 0.085,
        );
        // rosettes on tail
        final spot = Paint()
          ..color = p.accent.withValues(alpha: 0.45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * 0.012;
        for (double t in [0.2, 0.45, 0.7]) {
          final off = Offset(
            bodyC.dx + s * (0.18 + t * 0.1),
            bodyC.dy + s * (0.06 - t * 0.16),
          );
          canvas.drawCircle(off, s * 0.02, spot);
        }
        break;
      case PetSpecies.ironBear:
        canvas.drawCircle(
          Offset(bodyC.dx + s * 0.17, bodyC.dy - s * 0.02),
          s * 0.038,
          Paint()..color = p.coatDark,
        );
        break;
    }
  }

  void _drawBody(
    Canvas canvas,
    Size size,
    Offset bodyC,
    double scale, {
    bool awakened = false,
  }) {
    final w = size.width;
    final s = w * scale;
    final p = pal;
    // torso
    final torsoR = s * 0.175;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(bodyC.dx, bodyC.dy + s * 0.02),
        width: torsoR * 2.05,
        height: torsoR * 1.9,
      ),
      Paint()..color = p.coat,
    );
    // chest/belly markings
    if (species == PetSpecies.redPanda) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(bodyC.dx, bodyC.dy + s * 0.06),
          width: torsoR * 1.15,
          height: torsoR * 1.1,
        ),
        Paint()..color = p.coatDark.withValues(alpha: 0.45),
      );
    } else if (species == PetSpecies.forestFox) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(bodyC.dx, bodyC.dy + s * 0.07),
          width: torsoR * 1.05,
          height: torsoR * 1.15,
        ),
        Paint()..color = p.cream,
      );
    } else if (species == PetSpecies.snowLeopard) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(bodyC.dx, bodyC.dy + s * 0.07),
          width: torsoR * 1.1,
          height: torsoR * 1.1,
        ),
        Paint()..color = p.cream,
      );
      final spot = Paint()
        ..color = p.accent.withValues(alpha: 0.3)
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.012;
      for (final o in [Offset(-0.04, 0.0), Offset(0.05, -0.02)]) {
        canvas.drawCircle(
          bodyC + Offset(o.dx * s, o.dy * s + s * 0.02),
          s * 0.022,
          spot,
        );
      }
    } else {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(bodyC.dx, bodyC.dy + s * 0.06),
            width: torsoR * 0.85,
            height: torsoR * 0.95,
          ),
          Radius.circular(s * 0.05),
        ),
        Paint()..color = p.cream.withValues(alpha: 0.7),
      );
    }
    // paws/feet
    for (final sgn in [-1.0, 1.0]) {
      final foot = Offset(bodyC.dx + sgn * s * 0.095, bodyC.dy + s * 0.19);
      if (species == PetSpecies.ironBear) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: foot, width: s * 0.09, height: s * 0.055),
            Radius.circular(s * 0.025),
          ),
          Paint()..color = p.coatDark,
        );
        canvas.drawCircle(
          foot.translate(0, s * 0.005),
          s * 0.018,
          Paint()..color = p.cream.withValues(alpha: 0.35),
        );
      } else if (species == PetSpecies.forestFox) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: foot, width: s * 0.075, height: s * 0.05),
            Radius.circular(s * 0.02),
          ),
          Paint()..color = p.cream,
        );
      } else {
        canvas.drawOval(
          Rect.fromCenter(center: foot, width: s * 0.08, height: s * 0.05),
          Paint()
            ..color = p.cream.withValues(
              alpha: species == PetSpecies.snowLeopard ? 0.95 : 0.7,
            ),
        );
      }
    }
    if (awakened) {
      // emerald pathfinder cape/bandana with gold clasp
      final cape = Path()
        ..moveTo(bodyC.dx - s * 0.12, bodyC.dy - s * 0.12)
        ..quadraticBezierTo(
          bodyC.dx,
          bodyC.dy + s * 0.02,
          bodyC.dx + s * 0.12,
          bodyC.dy - s * 0.12,
        )
        ..lineTo(bodyC.dx + s * 0.16, bodyC.dy + s * 0.08)
        ..quadraticBezierTo(
          bodyC.dx,
          bodyC.dy + s * 0.16,
          bodyC.dx - s * 0.16,
          bodyC.dy + s * 0.08,
        )
        ..close();
      canvas.drawPath(
        cape,
        Paint()..color = const Color(0xFF2D8F5B).withValues(alpha: 0.9),
      );
      canvas.drawCircle(
        Offset(bodyC.dx, bodyC.dy - s * 0.08),
        s * 0.028,
        Paint()..color = const Color(0xFFE9C46A),
      );
      canvas.drawCircle(
        Offset(bodyC.dx, bodyC.dy - s * 0.08),
        s * 0.012,
        Paint()..color = const Color(0xFF1B4332),
      );
    }
  }

  void _drawHead(
    Canvas canvas,
    Size size,
    Offset c, {
    double scale = 1.0,
    bool bigEyes = false,
    bool showBody = false,
    bool awakened = false,
  }) {
    final s = size.width * scale;
    final p = pal;
    _drawEars(canvas, c, s, p);
    // head shape per species
    if (species == PetSpecies.ironBear) {
      final rect = RRect.fromRectAndRadius(
        Rect.fromCenter(center: c, width: s * 0.7, height: s * 0.62),
        Radius.circular(s * 0.22),
      );
      canvas.drawRRect(rect, Paint()..color = p.coat);
      // box muzzle
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: c.translate(0, s * 0.12),
            width: s * 0.34,
            height: s * 0.22,
          ),
          Radius.circular(s * 0.1),
        ),
        Paint()..color = const Color(0xFFB0BCC4),
      );
      // chest crescent hint not on head; cheek fur
    } else if (species == PetSpecies.forestFox) {
      final path = Path()
        ..moveTo(c.dx, c.dy - s * 0.34)
        ..quadraticBezierTo(
          c.dx + s * 0.28,
          c.dy - s * 0.18,
          c.dx + s * 0.3,
          c.dy + s * 0.06,
        )
        ..quadraticBezierTo(
          c.dx + s * 0.16,
          c.dy + s * 0.32,
          c.dx,
          c.dy + s * 0.28,
        )
        ..quadraticBezierTo(
          c.dx - s * 0.16,
          c.dy + s * 0.32,
          c.dx - s * 0.3,
          c.dy + s * 0.06,
        )
        ..quadraticBezierTo(
          c.dx - s * 0.28,
          c.dy - s * 0.18,
          c.dx,
          c.dy - s * 0.34,
        );
      canvas.drawPath(path, Paint()..color = p.coat);
      // white cheek bib split
      canvas.drawOval(
        Rect.fromCenter(
          center: c.translate(0, s * 0.12),
          width: s * 0.34,
          height: s * 0.28,
        ),
        Paint()..color = p.cream,
      );
      canvas.drawCircle(
        c.translate(-s * 0.16, s * 0.02),
        s * 0.1,
        Paint()..color = p.cream.withValues(alpha: 0.95),
      );
      canvas.drawCircle(
        c.translate(s * 0.16, s * 0.02),
        s * 0.1,
        Paint()..color = p.cream.withValues(alpha: 0.95),
      );
    } else if (species == PetSpecies.snowLeopard) {
      canvas.drawCircle(c, s * 0.34, Paint()..color = p.coat);
      // rosettes forehead
      final spot = Paint()
        ..color = p.accent.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.014;
      canvas.drawCircle(c.translate(-s * 0.14, -s * 0.14), s * 0.04, spot);
      canvas.drawCircle(c.translate(s * 0.14, -s * 0.14), s * 0.04, spot);
      canvas.drawOval(
        Rect.fromCenter(
          center: c.translate(0, s * 0.14),
          width: s * 0.28,
          height: s * 0.2,
        ),
        Paint()..color = p.cream,
      );
    } else {
      // red panda: wide fluffy cheeks
      canvas.drawCircle(
        c.translate(-s * 0.18, s * 0.0),
        s * 0.2,
        Paint()..color = p.coat,
      );
      canvas.drawCircle(
        c.translate(s * 0.18, s * 0.0),
        s * 0.2,
        Paint()..color = p.coat,
      );
      canvas.drawCircle(c, s * 0.32, Paint()..color = p.coat);
      // cream tear masks
      canvas.drawOval(
        Rect.fromCenter(
          center: c.translate(-s * 0.13, -s * 0.03),
          width: s * 0.16,
          height: s * 0.18,
        ),
        Paint()..color = p.cream.withValues(alpha: 0.95),
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: c.translate(s * 0.13, -s * 0.03),
          width: s * 0.16,
          height: s * 0.18,
        ),
        Paint()..color = p.cream.withValues(alpha: 0.95),
      );
      // dark espresso cheeks
      canvas.drawCircle(
        c.translate(-s * 0.22, s * 0.06),
        s * 0.09,
        Paint()..color = p.accent.withValues(alpha: 0.55),
      );
      canvas.drawCircle(
        c.translate(s * 0.22, s * 0.06),
        s * 0.09,
        Paint()..color = p.accent.withValues(alpha: 0.55),
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: c.translate(0, s * 0.14),
          width: s * 0.22,
          height: s * 0.16,
        ),
        Paint()..color = p.cream,
      );
    }
    _drawFace(canvas, c, s, p, bigEyes: bigEyes);
    if (awakened) {
      // botanical crown/halo aura
      canvas.drawCircle(
        c.translate(0, -s * 0.34),
        s * 0.22,
        Paint()
          ..color = const Color(0xFF74C69D).withValues(alpha: 0.22)
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * 0.03,
      );
      _leaf(
        canvas,
        c.translate(-s * 0.08, -s * 0.42),
        s * 0.07,
        -0.4,
        Paint()..color = const Color(0xFF58B37C),
      );
      _leaf(
        canvas,
        c.translate(s * 0.08, -s * 0.42),
        s * 0.07,
        0.4,
        Paint()..color = const Color(0xFF74C69D),
      );
      canvas.drawCircle(
        c.translate(0, -s * 0.46),
        s * 0.018,
        Paint()..color = const Color(0xFFE9C46A),
      );
    }
  }

  void _drawEars(Canvas canvas, Offset c, double s, _Pal p) {
    for (final sgn in [-1.0, 1.0]) {
      switch (species) {
        case PetSpecies.redPanda:
          final ear = Path()
            ..moveTo(c.dx + sgn * s * 0.18, c.dy - s * 0.2)
            ..quadraticBezierTo(
              c.dx + sgn * s * 0.3,
              c.dy - s * 0.42,
              c.dx + sgn * s * 0.36,
              c.dy - s * 0.18,
            )
            ..quadraticBezierTo(
              c.dx + sgn * s * 0.27,
              c.dy - s * 0.12,
              c.dx + sgn * s * 0.18,
              c.dy - s * 0.2,
            );
          canvas.drawPath(ear, Paint()..color = p.coat);
          final inner = Path()
            ..moveTo(c.dx + sgn * s * 0.22, c.dy - s * 0.22)
            ..quadraticBezierTo(
              c.dx + sgn * s * 0.29,
              c.dy - s * 0.34,
              c.dx + sgn * s * 0.32,
              c.dy - s * 0.21,
            )
            ..close();
          canvas.drawPath(inner, Paint()..color = p.cream);
          canvas.drawPath(
            ear,
            Paint()
              ..color = p.cream.withValues(alpha: 0.5)
              ..style = PaintingStyle.stroke
              ..strokeWidth = s * 0.02,
          );
          break;
        case PetSpecies.forestFox:
          final ear = Path()
            ..moveTo(c.dx + sgn * s * 0.16, c.dy - s * 0.18)
            ..quadraticBezierTo(
              c.dx + sgn * s * 0.24,
              c.dy - s * 0.48,
              c.dx + sgn * s * 0.3,
              c.dy - s * 0.16,
            )
            ..close();
          canvas.drawPath(ear, Paint()..color = p.coat);
          // dark tip
          final tip = Path()
            ..moveTo(c.dx + sgn * s * 0.19, c.dy - s * 0.26)
            ..quadraticBezierTo(
              c.dx + sgn * s * 0.24,
              c.dy - s * 0.46,
              c.dx + sgn * s * 0.28,
              c.dy - s * 0.24,
            )
            ..close();
          canvas.drawPath(tip, Paint()..color = const Color(0xFF2B2118));
          final inner = Path()
            ..moveTo(c.dx + sgn * s * 0.2, c.dy - s * 0.2)
            ..quadraticBezierTo(
              c.dx + sgn * s * 0.24,
              c.dy - s * 0.34,
              c.dx + sgn * s * 0.27,
              c.dy - s * 0.2,
            )
            ..close();
          canvas.drawPath(
            inner,
            Paint()..color = p.cream.withValues(alpha: 0.9),
          );
          break;
        case PetSpecies.snowLeopard:
          canvas.drawCircle(
            Offset(c.dx + sgn * s * 0.24, c.dy - s * 0.24),
            s * 0.1,
            Paint()..color = p.coat,
          );
          canvas.drawCircle(
            Offset(c.dx + sgn * s * 0.24, c.dy - s * 0.24),
            s * 0.06,
            Paint()..color = p.cream,
          );
          break;
        case PetSpecies.ironBear:
          canvas.drawCircle(
            Offset(c.dx + sgn * s * 0.26, c.dy - s * 0.22),
            s * 0.095,
            Paint()..color = p.coat,
          );
          canvas.drawCircle(
            Offset(c.dx + sgn * s * 0.26, c.dy - s * 0.22),
            s * 0.055,
            Paint()..color = p.coatLight.withValues(alpha: 0.6),
          );
          break;
      }
    }
  }

  void _drawFace(
    Canvas canvas,
    Offset c,
    double s,
    _Pal p, {
    bool bigEyes = false,
  }) {
    final eyeH = bigEyes ? s * 0.16 : s * 0.13;
    final eyeW = bigEyes ? s * 0.13 : s * 0.11;
    for (final sgn in [-1.0, 1.0]) {
      final ec = c.translate(sgn * s * 0.13, -s * 0.01);
      canvas.drawOval(
        Rect.fromCenter(center: ec, width: eyeW, height: eyeH),
        Paint()..color = p.eye,
      );
      canvas.drawCircle(
        ec.translate(-s * 0.02, -s * 0.03),
        s * 0.028,
        Paint()..color = Colors.white,
      );
      canvas.drawCircle(
        ec.translate(s * 0.018, s * 0.015),
        s * 0.012,
        Paint()..color = Colors.white.withValues(alpha: 0.85),
      );
      if (species == PetSpecies.ironBear) {
        canvas.drawCircle(
          ec,
          s * 0.018,
          Paint()..color = const Color(0xFFB07A3A).withValues(alpha: 0.8),
        ); // warm amber hint
      }
    }
    // nose
    if (species == PetSpecies.ironBear) {
      canvas.drawOval(
        Rect.fromCenter(
          center: c.translate(0, s * 0.1),
          width: s * 0.055,
          height: s * 0.04,
        ),
        Paint()..color = p.accent,
      );
    } else if (species == PetSpecies.forestFox) {
      canvas.drawCircle(
        c.translate(0, s * 0.14),
        s * 0.022,
        Paint()..color = p.accent,
      );
    } else {
      canvas.drawOval(
        Rect.fromCenter(
          center: c.translate(0, s * 0.12),
          width: s * 0.045,
          height: s * 0.032,
        ),
        Paint()..color = p.accent,
      );
    }
    // smile
    final mouth = Paint()
      ..color = p.accent.withValues(alpha: 0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.012
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCenter(
        center: c.translate(-s * 0.03, s * 0.155),
        width: s * 0.06,
        height: s * 0.035,
      ),
      0.05 * math.pi,
      0.9 * math.pi,
      false,
      mouth,
    );
    canvas.drawArc(
      Rect.fromCenter(
        center: c.translate(s * 0.03, s * 0.155),
        width: s * 0.06,
        height: s * 0.035,
      ),
      0.05 * math.pi,
      0.9 * math.pi,
      false,
      mouth,
    );
  }

  void _drawAwakenedAura(Canvas canvas, Size size, Offset c) {
    final w = size.width;
    // floating golden fireflies
    final rng = [
      Offset(-0.32, -0.28),
      Offset(0.34, -0.22),
      Offset(-0.36, 0.02),
      Offset(0.36, 0.05),
      Offset(-0.18, -0.38),
      Offset(0.2, -0.36),
    ];
    for (int i = 0; i < rng.length; i++) {
      final p = Offset(c.dx + rng[i].dx * w, c.dy + rng[i].dy * w);
      canvas.drawCircle(
        p,
        w * 0.014,
        Paint()..color = const Color(0xFFE9C46A).withValues(alpha: 0.75),
      );
      canvas.drawCircle(
        p,
        w * 0.03,
        Paint()..color = const Color(0xFFE9C46A).withValues(alpha: 0.18),
      );
    }
  }

  void _leaf(Canvas canvas, Offset o, double s, double angle, Paint p) {
    canvas.save();
    canvas.translate(o.dx, o.dy);
    canvas.rotate(angle);
    final path = Path()
      ..moveTo(0, -s * 0.55)
      ..quadraticBezierTo(s * 0.55, 0, 0, s * 0.55)
      ..quadraticBezierTo(-s * 0.55, 0, 0, -s * 0.55);
    canvas.drawPath(path, p);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _CompanionPainter oldDelegate) {
    return oldDelegate.pet != pet ||
        oldDelegate.isFeeding != isFeeding ||
        oldDelegate.isEvolving != isEvolving ||
        oldDelegate.isDark != isDark;
  }
}

class _Pal {
  final Color coat,
      coatDark,
      coatLight,
      cream,
      accent,
      eye,
      eggShell,
      eggAlt,
      eggMark;
  const _Pal({
    required this.coat,
    required this.coatDark,
    required this.coatLight,
    required this.cream,
    required this.accent,
    required this.eye,
    required this.eggShell,
    required this.eggAlt,
    required this.eggMark,
  });
}

class PetFaceAvatar extends StatelessWidget {
  final PetSpecies species;
  final double size;
  const PetFaceAvatar({super.key, required this.species, this.size = 44});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: ClipOval(
        child: PetCanvas(
          pet: Pet(
            id: 'face_${species.id}',
            name: species.name,
            species: species,
            level: 4,
          ),
          size: size,
        ),
      ),
    );
  }
}
