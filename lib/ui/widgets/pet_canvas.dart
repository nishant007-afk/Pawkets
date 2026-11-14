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
        _drawEggStage(canvas, size, c, cracked: false);
        break;
      case PetStage.hatchling:
        _drawEggStage(canvas, size, c, cracked: true);
        break;
      case PetStage.juvenile:
        _drawHabitatBase(canvas, size, c, lush: true);
        _drawFullBody(canvas, size, c, awakened: false);
        break;
      case PetStage.awakened:
        _drawHabitatBase(canvas, size, c, lush: true, glow: true);
        _drawFullBody(canvas, size, c, awakened: true);
        _drawAwakenedFx(canvas, size, c);
        break;
    }
  }

  void _drawProgressRing(Canvas canvas, Size size, Offset c) {
    final ringRect = Rect.fromCircle(center: c, radius: size.width * 0.46);
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.03
      ..color = isDark ? const Color(0xFF23312A) : const Color(0xFFE2DFD7);
    canvas.drawArc(ringRect, -math.pi / 2, math.pi * 2, false, track);
    final prog = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = size.width * 0.03
      ..color = const Color(0xFF58B37C);
    canvas.drawArc(ringRect, -math.pi / 2, math.pi * 2 * pet.progressToNextLevel.clamp(0.0, 1.0), false, prog);
  }

  void _drawNest(Canvas canvas, Size size, Offset c, {bool frontOnly = false}) {
    final baseY = c.dy + size.height * 0.22;
    final cx = c.dx;
    final w = size.width;
    if (!frontOnly) {
      // back twigs
      final back = Paint()..color = const Color(0xFF6B4423)..style = PaintingStyle.stroke..strokeCap = StrokeCap.round..strokeWidth = w * 0.028;
      for (int i = 0; i < 5; i++) {
        final dx = -w * 0.22 + i * w * 0.11;
        final p = Path()
          ..moveTo(cx + dx - w * 0.05, baseY - w * 0.02)
          ..quadraticBezierTo(cx + dx, baseY + w * 0.03, cx + dx + w * 0.07, baseY - w * 0.03);
        canvas.drawPath(p, back);
      }
      // moss tufts
      final moss = Paint()..color = const Color(0xFF5E8C4A);
      for (final off in [Offset(-w * 0.16, baseY - w * 0.01), Offset(-w * 0.04, baseY + w * 0.015), Offset(w * 0.09, baseY), Offset(w * 0.18, baseY - w * 0.01)]) {
        canvas.drawOval(Rect.fromCenter(center: Offset(cx + off.dx, off.dy), width: w * 0.08, height: w * 0.035), moss);
      }
      // leaves
      final leaf = Paint()..color = const Color(0xFF4F7A3E);
      _leaf(canvas, Offset(cx - w * 0.2, baseY - w * 0.03), w * 0.06, -0.7, leaf);
      _leaf(canvas, Offset(cx + w * 0.19, baseY - w * 0.025), w * 0.055, 0.8, leaf);
    }
    // front nest rim
    final rim = Paint()..color = const Color(0xFF7A4E2D)..style = PaintingStyle.stroke..strokeCap = StrokeCap.round..strokeWidth = w * 0.032;
    final p1 = Path()
      ..moveTo(cx - w * 0.24, baseY)
      ..quadraticBezierTo(cx, baseY + w * 0.07, cx + w * 0.24, baseY);
    canvas.drawPath(p1, rim);
    final p2 = Path()
      ..moveTo(cx - w * 0.21, baseY - w * 0.025)
      ..quadraticBezierTo(cx, baseY + w * 0.045, cx + w * 0.21, baseY - w * 0.02);
    canvas.drawPath(p2, rim..strokeWidth = w * 0.022..color = const Color(0xFF8B5A2B));
    final twig2 = Paint()..color = const Color(0xFF946235)..style = PaintingStyle.stroke..strokeCap = StrokeCap.round..strokeWidth = w * 0.016;
    for (int i = -2; i <= 2; i++) {
      canvas.drawLine(Offset(cx + i * w * 0.06, baseY - w * 0.01), Offset(cx + i * w * 0.06 + w * 0.02, baseY - w * 0.05), twig2);
    }
  }

  void _leaf(Canvas canvas, Offset o, double s, double angle, Paint p) {
    canvas.save();
    canvas.translate(o.dx, o.dy);
    canvas.rotate(angle);
    final path = Path()
      ..moveTo(0, -s * 0.5)
      ..quadraticBezierTo(s * 0.45, 0, 0, s * 0.5)
      ..quadraticBezierTo(-s * 0.45, 0, 0, -s * 0.5);
    canvas.drawPath(path, p);
    canvas.restore();
  }

  void _drawEggStage(Canvas canvas, Size size, Offset c, {required bool cracked}) {
    _drawNest(canvas, size, c);
    final w = size.width;
    final eggCenter = Offset(c.dx, c.dy + w * 0.04);
    final eggRect = Rect.fromCenter(center: eggCenter, width: w * 0.36, height: w * 0.46);
    final rrect = RRect.fromRectAndRadius(eggRect, Radius.elliptical(w * 0.18, w * 0.23));

    if (!cracked) {
      _drawSpeciesEgg(canvas, rrect, eggRect, w);
    } else {
      _drawHatchling(canvas, size, c, rrect, eggRect);
    }
    _drawNest(canvas, size, c, frontOnly: true);
  }

  void _drawSpeciesEgg(Canvas canvas, RRect rrect, Rect eggRect, double w) {
    Color shell, band, speck, glow;
    switch (species) {
      case PetSpecies.redPanda:
        shell = const Color(0xFFF3E6D8); band = const Color(0xFFB8573A); speck = const Color(0xFFC97A4A); glow = const Color(0xFFFFD9B3);
        break;
      case PetSpecies.forestFox:
        shell = const Color(0xFFF6E7C8); band = const Color(0xFFD08A2E); speck = const Color(0xFFB8642A); glow = const Color(0xFFFFE8B0);
        break;
      case PetSpecies.snowLeopard:
        shell = const Color(0xFFDCECF4); band = const Color(0xFF607D8B); speck = const Color(0xFF455A64); glow = const Color(0xFFE8F7FF);
        break;
      case PetSpecies.ironBear:
        shell = const Color(0xFFBCC7CF); band = const Color(0xFF45515B); speck = const Color(0xFF2F3942); glow = const Color(0xFFE6F1E8);
        break;
    }
    canvas.drawRRect(rrect, Paint()..color = shell);
    final path = Path()..addRRect(rrect);
    canvas.save();
    canvas.clipPath(path);
    // inner glow
    final glowPaint = Paint()
      ..shader = RadialGradient(colors: [glow.withValues(alpha: 0.55), glow.withValues(alpha: 0.0)])
          .createShader(Rect.fromCircle(center: Offset(eggRect.center.dx, eggRect.center.dy - eggRect.height * 0.05), radius: eggRect.width * 0.7));
    canvas.drawRect(eggRect, glowPaint);
    // species patterns
    final bandPaint = Paint()..color = band.withValues(alpha: 0.85)..style = PaintingStyle.stroke..strokeCap = StrokeCap.round..strokeWidth = w * 0.018;
    if (species == PetSpecies.ironBear) {
      for (int i = 0; i < 4; i++) {
        final y = eggRect.top + eggRect.height * (0.28 + i * 0.16);
        canvas.drawLine(Offset(eggRect.left + eggRect.width * 0.18, y), Offset(eggRect.right - eggRect.width * 0.18, y - w * 0.02), bandPaint);
      }
      // crest marks
      canvas.drawPath(Path()
        ..moveTo(eggRect.center.dx, eggRect.top + eggRect.height * 0.18)
        ..lineTo(eggRect.center.dx - w * 0.03, eggRect.top + eggRect.height * 0.28)
        ..lineTo(eggRect.center.dx + w * 0.03, eggRect.top + eggRect.height * 0.28)
        ..close(), Paint()..color = band.withValues(alpha: 0.7));
    } else if (species == PetSpecies.snowLeopard) {
      final spot = Paint()..color = speck.withValues(alpha: 0.55)..style = PaintingStyle.stroke..strokeWidth = w * 0.01;
      final rnd = math.Random(7);
      for (int i = 0; i < 10; i++) {
        final dx = eggRect.left + eggRect.width * (0.2 + rnd.nextDouble() * 0.6);
        final dy = eggRect.top + eggRect.height * (0.18 + rnd.nextDouble() * 0.64);
        canvas.drawCircle(Offset(dx, dy), w * 0.022 + rnd.nextDouble() * w * 0.012, spot);
      }
      // crystalline highlights
      final hi = Paint()..color = Colors.white.withValues(alpha: 0.22);
      canvas.drawLine(Offset(eggRect.left + eggRect.width * 0.3, eggRect.top + eggRect.height * 0.2), Offset(eggRect.left + eggRect.width * 0.38, eggRect.top + eggRect.height * 0.35), Paint()..color = Colors.white.withValues(alpha: 0.25)..strokeWidth = w * 0.008..strokeCap = StrokeCap.round);
    } else {
      for (int i = 0; i < 4; i++) {
        final y = eggRect.top + eggRect.height * (0.3 + i * 0.17);
        final p = Path()
          ..moveTo(eggRect.left + 4, y)
          ..quadraticBezierTo(eggRect.center.dx, y + w * 0.03, eggRect.right - 4, y - w * 0.01);
        canvas.drawPath(p, bandPaint);
      }
      if (species == PetSpecies.forestFox) {
        // leaf-shaped markings
        final lp = Paint()..color = speck.withValues(alpha: 0.35);
        _leaf(canvas, Offset(eggRect.left + eggRect.width * 0.32, eggRect.top + eggRect.height * 0.45), w * 0.045, -0.4, lp);
        _leaf(canvas, Offset(eggRect.right - eggRect.width * 0.3, eggRect.top + eggRect.height * 0.58), w * 0.04, 0.5, lp);
      }
      final rnd = math.Random(species.index + 3);
      final sp = Paint()..color = speck.withValues(alpha: 0.45);
      for (int i = 0; i < 12; i++) {
        canvas.drawCircle(Offset(eggRect.left + eggRect.width * (0.15 + rnd.nextDouble() * 0.7), eggRect.top + eggRect.height * (0.15 + rnd.nextDouble() * 0.7)), w * 0.007, sp);
      }
    }
    // highlight
    canvas.drawOval(Rect.fromCenter(center: Offset(eggRect.left + eggRect.width * 0.32, eggRect.top + eggRect.height * 0.26), width: eggRect.width * 0.18, height: eggRect.height * 0.26), Paint()..color = Colors.white.withValues(alpha: 0.18));
    // mossy base accent for bear
    if (species == PetSpecies.ironBear) {
      canvas.drawOval(Rect.fromCenter(center: Offset(eggRect.center.dx, eggRect.bottom - eggRect.height * 0.08), width: eggRect.width * 0.7, height: eggRect.height * 0.12), Paint()..color = const Color(0xFF6E8B5E).withValues(alpha: 0.35));
    }
    canvas.restore();
    // outline
    canvas.drawRRect(rrect, Paint()..color = Colors.white.withValues(alpha: 0.06)..style = PaintingStyle.stroke..strokeWidth = 1.2);
  }

  void _drawHatchling(Canvas canvas, Size size, Offset c, RRect rrect, Rect eggRect) {
    final w = size.width;
    // bottom cracked shell half in nest
    final shellPath = Path()..addRRect(rrect);
    canvas.save();
    canvas.clipPath(shellPath);
    // draw shell background
    Color shell; switch (species) { case PetSpecies.redPanda: shell = const Color(0xFFF3E6D8); break; case PetSpecies.forestFox: shell = const Color(0xFFF6E7C8); break; case PetSpecies.snowLeopard: shell = const Color(0xFFDCECF4); break; case PetSpecies.ironBear: shell = const Color(0xFFBCC7CF); break; }
    canvas.drawRect(eggRect, Paint()..color = shell.withValues(alpha: 0.95));
    canvas.restore();
    // clip bottom half for shell base
    canvas.save();
    canvas.clipRect(Rect.fromLTRB(eggRect.left - 10, eggRect.center.dy + w * 0.01, eggRect.right + 10, eggRect.bottom + 10));
    _drawSpeciesEgg(canvas, rrect, eggRect, w);
    canvas.restore();
    // cracked rim zigzag
    final crack = Paint()..color = shell.withValues(alpha: 0.98)..style = PaintingStyle.stroke..strokeWidth = w * 0.02..strokeCap = StrokeCap.round..strokeJoin = StrokeJoin.round;
    final zig = Path()..moveTo(eggRect.left + w * 0.03, eggRect.center.dy);
    final pts = [Offset(-0.1, -0.035), Offset(-0.04, 0.03), Offset(0.02, -0.04), Offset(0.08, 0.025), Offset(0.13, -0.03)];
    for (final p in pts) { zig.lineTo(eggRect.center.dx + p.dx * w, eggRect.center.dy + p.dy * w); }
    zig.lineTo(eggRect.right - w * 0.03, eggRect.center.dy - w * 0.005);
    canvas.drawPath(zig, crack);
    // baby peeking out
    final headC = Offset(c.dx, eggRect.top + eggRect.height * 0.36);
    _drawBabyHead(canvas, size, headC, scale: 0.62);
    // tiny paws gripping rim
    final pawPaint = Paint()..color = _furMain.withValues(alpha: 0.95);
    for (final sign in [-1.0, 1.0]) {
      canvas.drawOval(Rect.fromCenter(center: Offset(c.dx + sign * w * 0.11, eggRect.center.dy - w * 0.01), width: w * 0.055, height: w * 0.035), pawPaint);
    }
  }

  Color get _furMain {
    switch (species) { case PetSpecies.redPanda: return const Color(0xFFC86446); case PetSpecies.forestFox: return const Color(0xFFD97F38); case PetSpecies.snowLeopard: return const Color(0xFF90A4AE); case PetSpecies.ironBear: return const Color(0xFF606C76); }
  }
  Color get _furLight {
    switch (species) { case PetSpecies.redPanda: return const Color(0xFFF4EAE1); case PetSpecies.forestFox: return const Color(0xFFF5EDE3); case PetSpecies.snowLeopard: return const Color(0xFFF2F7FA); case PetSpecies.ironBear: return const Color(0xFF9AA5AE); }
  }
  Color get _furDark {
    switch (species) { case PetSpecies.redPanda: return const Color(0xFF3B2318); case PetSpecies.forestFox: return const Color(0xFF5B3518); case PetSpecies.snowLeopard: return const Color(0xFF546E7A); case PetSpecies.ironBear: return const Color(0xFF3E4A54); }
  }

  void _drawBabyHead(Canvas canvas, Size size, Offset c, {double scale = 1.0}) {
    final s = size.width * scale;
    // ears
    final ear = Paint()..color = _furMain;
    if (species == PetSpecies.forestFox) {
      for (final sign in [-1.0, 1.0]) {
        final e = Path()..moveTo(c.dx + sign*s*0.12, c.dy - s*0.08)..lineTo(c.dx + sign*s*0.22, c.dy - s*0.32)..lineTo(c.dx + sign*s*0.28, c.dy - s*0.05)..close();
        canvas.drawPath(e, ear);
        final inner = Path()..moveTo(c.dx + sign*s*0.16, c.dy - s*0.12)..lineTo(c.dx + sign*s*0.22, c.dy - s*0.28)..lineTo(c.dx + sign*s*0.24, c.dy - s*0.1)..close();
        canvas.drawPath(inner, Paint()..color = _furLight);
      }
    } else if (species == PetSpecies.ironBear || species == PetSpecies.snowLeopard) {
      for (final sign in [-1.0, 1.0]) {
        canvas.drawCircle(Offset(c.dx + sign*s*0.22, c.dy - s*0.18), s*0.11, ear);
        canvas.drawCircle(Offset(c.dx + sign*s*0.22, c.dy - s*0.18), s*0.06, Paint()..color = _furLight.withValues(alpha: 0.7));
      }
    } else {
      for (final sign in [-1.0, 1.0]) {
        final e = Path()..moveTo(c.dx + sign*s*0.16, c.dy - s*0.12)..lineTo(c.dx + sign*s*0.28, c.dy - s*0.3)..lineTo(c.dx + sign*s*0.32, c.dy - s*0.08)..close();
        canvas.drawPath(e, ear);
        canvas.drawPath(Path()..moveTo(c.dx + sign*s*0.21, c.dy - s*0.16)..lineTo(c.dx + sign*s*0.27, c.dy - s*0.27)..lineTo(c.dx + sign*s*0.28, c.dy - s*0.14)..close(), Paint()..color = _furLight);
      }
    }
    // head
    final headRect = Rect.fromCenter(center: c.translate(0, s*0.02), width: s*0.62, height: s*0.52);
    canvas.drawRRect(RRect.fromRectAndRadius(headRect, Radius.circular(s*0.24)), Paint()..color = _furMain);
    // cheeks/markings
    if (species == PetSpecies.redPanda) {
      canvas.drawOval(Rect.fromCenter(center: c.translate(-s*0.13, 0), width: s*0.16, height: s*0.14), Paint()..color = _furDark);
      canvas.drawOval(Rect.fromCenter(center: c.translate(s*0.13, 0), width: s*0.16, height: s*0.14), Paint()..color = _furDark);
      canvas.drawOval(Rect.fromCenter(center: c.translate(0, s*0.13), width: s*0.28, height: s*0.18), Paint()..color = _furLight);
    } else if (species == PetSpecies.forestFox) {
      canvas.drawOval(Rect.fromCenter(center: c.translate(-s*0.1, s*0.1), width: s*0.18, height: s*0.16), Paint()..color = _furLight);
      canvas.drawOval(Rect.fromCenter(center: c.translate(s*0.1, s*0.1), width: s*0.18, height: s*0.16), Paint()..color = _furLight);
      canvas.drawOval(Rect.fromCenter(center: c.translate(0, s*0.14), width: s*0.2, height: s*0.14), Paint()..color = _furLight);
    } else if (species == PetSpecies.snowLeopard) {
      canvas.drawOval(Rect.fromCenter(center: c.translate(0, s*0.13), width: s*0.3, height: s*0.18), Paint()..color = _furLight);
      final spot = Paint()..color = _furDark.withValues(alpha: 0.5)..style = PaintingStyle.stroke..strokeWidth = s*0.012;
      canvas.drawCircle(c.translate(-s*0.18, -s*0.06), s*0.03, spot);
      canvas.drawCircle(c.translate(s*0.17, -s*0.08), s*0.028, spot);
    } else {
      canvas.drawOval(Rect.fromCenter(center: c.translate(0, s*0.12), width: s*0.26, height: s*0.18), Paint()..color = _furLight);
    }
    // eyes big with catchlights
    for (final sign in [-1.0, 1.0]) {
      final ec = c.translate(sign * s * 0.12, -s * 0.01);
      canvas.drawOval(Rect.fromCenter(center: ec, width: s*0.11, height: s*0.13), Paint()..color = const Color(0xFF1C1F22));
      canvas.drawCircle(ec.translate(-s*0.018, -s*0.022), s*0.022, Paint()..color = Colors.white);
      canvas.drawCircle(ec.translate(s*0.012, s*0.01), s*0.01, Paint()..color = Colors.white.withValues(alpha: 0.8));
    }
    // rosy cheeks
    final blush = Paint()..color = const Color(0xFFE88A8A).withValues(alpha: 0.28);
    canvas.drawOval(Rect.fromCenter(center: c.translate(-s*0.2, s*0.07), width: s*0.09, height: s*0.05), blush);
    canvas.drawOval(Rect.fromCenter(center: c.translate(s*0.2, s*0.07), width: s*0.09, height: s*0.05), blush);
    // nose & mouth
    canvas.drawOval(Rect.fromCenter(center: c.translate(0, s*0.1), width: s*0.05, height: s*0.035), Paint()..color = _furDark.withValues(alpha: 0.9));
    final mouth = Paint()..color = _furDark.withValues(alpha: 0.8)..style = PaintingStyle.stroke..strokeWidth = s*0.012..strokeCap = StrokeCap.round;
    canvas.drawArc(Rect.fromCenter(center: c.translate(-s*0.025, s*0.14), width: s*0.05, height: s*0.03), 0, math.pi, false, mouth);
    canvas.drawArc(Rect.fromCenter(center: c.translate(s*0.025, s*0.14), width: s*0.05, height: s*0.03), 0, math.pi, false, mouth);
  }

  void _drawHabitatBase(Canvas canvas, Size size, Offset c, {bool lush = false, bool glow = false}) {
    final w = size.width;
    final baseY = c.dy + w * 0.28;
    final meadow = Paint()..color = isDark ? const Color(0xFF274233) : const Color(0xFFBFDDB4);
    canvas.drawOval(Rect.fromCenter(center: Offset(c.dx, baseY), width: w * 0.62, height: w * 0.18), meadow);
    final grass = Paint()..color = isDark ? const Color(0xFF3D6A49) : const Color(0xFF7FB069)..style = PaintingStyle.stroke..strokeWidth = w*0.012..strokeCap = StrokeCap.round;
    for (int i = -4; i <= 4; i++) {
      final x = c.dx + i * w * 0.055;
      canvas.drawLine(Offset(x, baseY - w*0.02), Offset(x + (i%2==0?1:-1)*w*0.012, baseY - w*0.06), grass);
    }
    if (glow) {
      canvas.drawOval(Rect.fromCenter(center: Offset(c.dx, baseY - w*0.02), width: w*0.5, height: w*0.12), Paint()..color = const Color(0xFF58B37C).withValues(alpha: 0.12));
    }
  }

  void _drawFullBody(Canvas canvas, Size size, Offset c, {required bool awakened}) {
    final w = size.width;
    final bodyC = Offset(c.dx, c.dy + w * 0.06);
    final bodyW = w * (awakened ? 0.46 : 0.42);
    final bodyH = w * (awakened ? 0.34 : 0.32);
    // tail behind
    _drawTail(canvas, size, bodyC, awakened: awakened);
    // body
    final bodyRect = Rect.fromCenter(center: Offset(bodyC.dx, bodyC.dy + w * 0.08), width: bodyW, height: bodyH);
    canvas.drawRRect(RRect.fromRectAndRadius(bodyRect, Radius.circular(bodyW * 0.45)), Paint()..color = _furMain);
    // belly
    canvas.drawOval(Rect.fromCenter(center: Offset(bodyC.dx, bodyC.dy + w * 0.11), width: bodyW * 0.55, height: bodyH * 0.55), Paint()..color = _furLight.withValues(alpha: 0.95));
    // front paws
    for (final sign in [-1.0, 1.0]) {
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(bodyC.dx + sign*w*0.09, bodyC.dy + w*0.23), width: w*0.08, height: w*0.07), Radius.circular(w*0.03)), Paint()..color = _furLight.withValues(alpha: 0.95));
    }
    // head
    final headC = Offset(c.dx, c.dy - w * 0.06);
    _drawBabyHead(canvas, size, headC, scale: awakened ? 0.82 : 0.76);
    // accessory / awakened aura collar
    if (awakened) {
      final collarRect = Rect.fromCenter(center: Offset(headC.dx, headC.dy + w*0.19), width: w*0.22, height: w*0.05);
      canvas.drawRRect(RRect.fromRectAndRadius(collarRect, Radius.circular(w*0.02)), Paint()..color = const Color(0xFF58B37C));
      canvas.drawCircle(Offset(headC.dx, headC.dy + w*0.19), w*0.015, Paint()..color = const Color(0xFFDFF7E8));
      // sprout leaf on head
      _leaf(canvas, Offset(headC.dx + w*0.02, headC.dy - w*0.23), w*0.07, 0.2, Paint()..color = const Color(0xFF58B37C));
    }
  }

  void _drawTail(Canvas canvas, Size size, Offset bodyC, {required bool awakened}) {
    final w = size.width;
    final paint = Paint()..color = _furMain..style = PaintingStyle.stroke..strokeCap = StrokeCap.round..strokeWidth = w * 0.075;
    switch (species) {
      case PetSpecies.redPanda:
        final path = Path()..moveTo(bodyC.dx + w*0.14, bodyC.dy + w*0.08)..quadraticBezierTo(bodyC.dx + w*0.34, bodyC.dy - w*0.02, bodyC.dx + w*0.28, bodyC.dy - w*0.18);
        canvas.drawPath(path, paint);
        // stripes
        final stripe = Paint()..color = _furLight.withValues(alpha: 0.9)..style = PaintingStyle.stroke..strokeWidth = w*0.03..strokeCap = StrokeCap.round;
        for (int i=0;i<3;i++){ final t=0.25+i*0.22; final p=Offset(bodyC.dx + w*(0.18+t*0.12), bodyC.dy + w*(0.04 - t*0.18)); canvas.drawLine(p.translate(-w*0.02, -w*0.01), p.translate(w*0.02, w*0.01), stripe);} 
        break;
      case PetSpecies.forestFox:
        final path = Path()..moveTo(bodyC.dx + w*0.14, bodyC.dy + w*0.1)..quadraticBezierTo(bodyC.dx + w*0.36, bodyC.dy + w*0.04, bodyC.dx + w*0.3, bodyC.dy - w*0.12);
        canvas.drawPath(path, paint);
        canvas.drawCircle(Offset(bodyC.dx + w*0.3, bodyC.dy - w*0.13), w*0.045, Paint()..color = _furLight);
        break;
      case PetSpecies.snowLeopard:
        final path = Path()..moveTo(bodyC.dx + w*0.13, bodyC.dy + w*0.1)..quadraticBezierTo(bodyC.dx + w*0.38, bodyC.dy + w*0.18, bodyC.dx + w*0.34, bodyC.dy - w*0.05);
        canvas.drawPath(path, paint..strokeWidth = w*0.06);
        final spot = Paint()..color = _furDark.withValues(alpha: 0.6);
        for (int i=0;i<4;i++){ canvas.drawCircle(Offset(bodyC.dx + w*(0.2+i*0.045), bodyC.dy + w*(0.08 - i*0.02)), w*0.012, spot);} 
        break;
      case PetSpecies.ironBear:
        canvas.drawCircle(Offset(bodyC.dx + w*0.18, bodyC.dy + w*0.02), w*0.045, Paint()..color = _furDark.withValues(alpha: 0.8));
        break;
    }
  }

  void _drawAwakenedFx(Canvas canvas, Size size, Offset c) {
    final w = size.width;
    final rnd = math.Random(pet.level * 17 + species.index);
    final colors = [const Color(0xFFFFE7A3), const Color(0xFF58B37C), const Color(0xFFB7F5D2)];
    for (int i = 0; i < 7; i++) {
      final a = (i / 7.0) * math.pi * 2 + rnd.nextDouble() * 0.4;
      final r = w * (0.28 + rnd.nextDouble() * 0.12);
      final p = Offset(c.dx + math.cos(a) * r, c.dy + math.sin(a) * r * 0.85 - w * 0.08);
      final col = colors[i % colors.length];
      canvas.drawCircle(p, w * 0.012, Paint()..color = col.withValues(alpha: 0.75));
      if (i % 2 == 0) {
        _spark(canvas, p, w * 0.02, col.withValues(alpha: 0.65));
      }
    }
  }

  void _spark(Canvas canvas, Offset o, double s, Color col) {
    final p = Paint()..color = col..strokeWidth = s*0.2..strokeCap = StrokeCap.round;
    canvas.drawLine(o.translate(-s,0), o.translate(s,0), p);
    canvas.drawLine(o.translate(0,-s), o.translate(0,s), p);
  }

  @override
  bool shouldRepaint(covariant _CompanionPainter oldDelegate) {
    return oldDelegate.pet != pet ||
        oldDelegate.isFeeding != isFeeding ||
        oldDelegate.isEvolving != isEvolving ||
        oldDelegate.isDark != isDark;
  }
}

class PetFaceAvatar extends StatelessWidget {
  final PetSpecies species;
  final double size;

  const PetFaceAvatar({super.key, required this.species, this.size = 44});

  @override
  Widget build(BuildContext context) {
    // Show juvenile face for avatars so species is recognizable
    return SizedBox(
      width: size,
      height: size,
      child: ClipOval(
        child: PetCanvas(
          pet: Pet(id: 'face_${species.id}', name: species.name, species: species, level: 3),
          size: size,
        ),
      ),
    );
  }
}
