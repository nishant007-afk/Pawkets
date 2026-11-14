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
        _drawHabitatBase(canvas, size, c);
        _drawCuteCreature(canvas, size, c, juvenile: true);
        break;
      case PetStage.awakened:
        _drawHabitatBase(canvas, size, c, glow: true);
        _drawCuteCreature(canvas, size, c, juvenile: false);
        _drawAwakenedFx(canvas, size, c);
        break;
    }
  }

  void _drawProgressRing(Canvas canvas, Size size, Offset c) {
    final ringRect = Rect.fromCircle(center: c, radius: size.width * 0.455);
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.028
      ..color = isDark ? const Color(0xFF23312A) : const Color(0xFFE2DFD7);
    canvas.drawArc(ringRect, -math.pi / 2, math.pi * 2, false, track);
    final prog = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = size.width * 0.03
      ..color = const Color(0xFF58B37C);
    canvas.drawArc(ringRect, -math.pi / 2, math.pi * 2 * pet.progressToNextLevel.clamp(0.0, 1.0), false, prog);
  }

  // --- Palette helpers ---
  Color get fur => switch (species) {
        PetSpecies.redPanda => const Color(0xFFD9784B),
        PetSpecies.forestFox => const Color(0xFFE38A3A),
        PetSpecies.snowLeopard => const Color(0xFFA9BCC6),
        PetSpecies.ironBear => const Color(0xFF73818C),
      };
  Color get furLight => switch (species) {
        PetSpecies.redPanda => const Color(0xFFFFF2E8),
        PetSpecies.forestFox => const Color(0xFFFFF3E3),
        PetSpecies.snowLeopard => const Color(0xFFF4FAFD),
        PetSpecies.ironBear => const Color(0xFFB9C4CC),
      };
  Color get furDark => switch (species) {
        PetSpecies.redPanda => const Color(0xFF6A3724),
        PetSpecies.forestFox => const Color(0xFF7A3E1A),
        PetSpecies.snowLeopard => const Color(0xFF5B7180),
        PetSpecies.ironBear => const Color(0xFF45525D),
      };
  Color get blush => const Color(0xFFFF9DB2);

  void _drawNest(Canvas canvas, Size size, Offset c, {bool front = false}) {
    final w = size.width;
    final baseY = c.dy + w * 0.23;
    final cx = c.dx;
    if (!front) {
      final back = Paint()..color = const Color(0xFF8B5A2B);
      canvas.drawOval(Rect.fromCenter(center: Offset(cx, baseY), width: w * 0.52, height: w * 0.14), back);
      // twigs
      final twig = Paint()..color = const Color(0xFFA66A35)..style = PaintingStyle.stroke..strokeCap = StrokeCap.round..strokeWidth = w * 0.02;
      for (int i = -3; i <= 3; i++) {
        final x = cx + i * w * 0.07;
        canvas.drawArc(Rect.fromCenter(center: Offset(x, baseY), width: w * 0.12, height: w * 0.08), math.pi, math.pi, false, twig);
      }
      // moss
      final moss = Paint()..color = const Color(0xFF6FA65B);
      for (final dx in [-0.17, -0.06, 0.06, 0.17]) {
        canvas.drawCircle(Offset(cx + dx * w, baseY - w * 0.01), w * 0.028, moss);
      }
      // leaves
      _leaf(canvas, Offset(cx - w * 0.22, baseY - w * 0.04), w * 0.045, -0.7, Paint()..color = const Color(0xFF5C9450));
      _leaf(canvas, Offset(cx + w * 0.22, baseY - w * 0.035), w * 0.042, 0.8, Paint()..color = const Color(0xFF5C9450));
    }
    // front rim
    final rim = Paint()..color = const Color(0xFF7A4E2D)..style = PaintingStyle.stroke..strokeCap = StrokeCap.round..strokeWidth = w * 0.03;
    canvas.drawArc(Rect.fromCenter(center: Offset(cx, baseY - w * 0.01), width: w * 0.5, height: w * 0.16), 0.15 * math.pi, 0.7 * math.pi, false, rim);
    final rim2 = Paint()..color = const Color(0xFF946235)..style = PaintingStyle.stroke..strokeCap = StrokeCap.round..strokeWidth = w * 0.018;
    canvas.drawArc(Rect.fromCenter(center: Offset(cx, baseY - w * 0.03), width: w * 0.44, height: w * 0.13), 0.18 * math.pi, 0.64 * math.pi, false, rim2);
  }

  void _leaf(Canvas canvas, Offset o, double s, double angle, Paint p) {
    canvas.save();
    canvas.translate(o.dx, o.dy);
    canvas.rotate(angle);
    final path = Path()
      ..moveTo(0, -s * 0.55)
      ..quadraticBezierTo(s * 0.5, 0, 0, s * 0.55)
      ..quadraticBezierTo(-s * 0.5, 0, 0, -s * 0.55);
    canvas.drawPath(path, p);
    canvas.restore();
  }

  void _drawEggStage(Canvas canvas, Size size, Offset c, {required bool cracked}) {
    _drawNest(canvas, size, c);
    final w = size.width;
    final eggCenter = Offset(c.dx, c.dy + w * 0.045);
    final eggRect = Rect.fromCenter(center: eggCenter, width: w * 0.36, height: w * 0.46);
    final rrect = RRect.fromRectAndRadius(eggRect, Radius.elliptical(w * 0.18, w * 0.23));

    if (!cracked) {
      _drawCuteEgg(canvas, rrect, eggRect, w);
    } else {
      _drawHatchling(canvas, size, c, rrect, eggRect);
    }
    _drawNest(canvas, size, c, front: true);
  }

  void _drawCuteEgg(Canvas canvas, RRect rrect, Rect eggRect, double w) {
    Color shell, accent, spot, glow;
    switch (species) {
      case PetSpecies.redPanda:
        shell = const Color(0xFFFFF4EA); accent = const Color(0xFFD9784B); spot = const Color(0xFFE9A06E); glow = const Color(0xFFFFDFC7);
        break;
      case PetSpecies.forestFox:
        shell = const Color(0xFFFFF6DF); accent = const Color(0xFFE38A3A); spot = const Color(0xFFF0B45E); glow = const Color(0xFFFFE9BF);
        break;
      case PetSpecies.snowLeopard:
        shell = const Color(0xFFEAF6FB); accent = const Color(0xFF6F8FA0); spot = const Color(0xFF8FAAB8); glow = const Color(0xFFEFFFFF);
        break;
      case PetSpecies.ironBear:
        shell = const Color(0xFFDDE6EC); accent = const Color(0xFF556673); spot = const Color(0xFF708493); glow = const Color(0xFFF0F7F2);
        break;
    }
    canvas.drawRRect(rrect, Paint()..color = shell);
    final path = Path()..addRRect(rrect);
    canvas.save();
    canvas.clipPath(path);
    canvas.drawRect(eggRect, Paint()..shader = RadialGradient(colors: [glow.withValues(alpha: 0.55), Colors.transparent], center: const Alignment(-0.2, -0.4), radius: 0.9).createShader(eggRect));
    // cute patterns
    if (species == PetSpecies.redPanda) {
      final band = Paint()..color = accent.withValues(alpha: 0.8)..style = PaintingStyle.stroke..strokeCap = StrokeCap.round..strokeWidth = w * 0.02;
      for (int i = 0; i < 3; i++) {
        final y = eggRect.top + eggRect.height * (0.38 + i * 0.16);
        canvas.drawArc(Rect.fromLTWH(eggRect.left + w*0.01, y - w*0.03, eggRect.width - w*0.02, w*0.08), 0.1*math.pi, 0.8*math.pi, false, band);
      }
      for (final off in [Offset(-0.1,-0.05), Offset(0.12,0.08), Offset(-0.05,0.18)]) {
        canvas.drawCircle(eggRect.center + Offset(off.dx*w, off.dy*w), w*0.012, Paint()..color = spot.withValues(alpha: 0.6));
      }
    } else if (species == PetSpecies.forestFox) {
      _leaf(canvas, Offset(eggRect.center.dx - w*0.05, eggRect.center.dy - w*0.02), w*0.05, -0.5, Paint()..color = accent.withValues(alpha: 0.35));
      _leaf(canvas, Offset(eggRect.center.dx + w*0.06, eggRect.center.dy + w*0.06), w*0.045, 0.6, Paint()..color = accent.withValues(alpha: 0.3));
      canvas.drawCircle(Offset(eggRect.center.dx, eggRect.top + eggRect.height*0.28), w*0.018, Paint()..color = spot.withValues(alpha: 0.5));
    } else if (species == PetSpecies.snowLeopard) {
      final sp = Paint()..color = accent.withValues(alpha: 0.45)..style = PaintingStyle.stroke..strokeWidth = w*0.012;
      for (final off in [Offset(-0.08,-0.08), Offset(0.09,-0.02), Offset(-0.04,0.08), Offset(0.07,0.14)]) {
        canvas.drawCircle(eggRect.center + Offset(off.dx*w, off.dy*w), w*0.022, sp);
      }
      canvas.drawCircle(Offset(eggRect.left + eggRect.width*0.3, eggRect.top + eggRect.height*0.22), w*0.01, Paint()..color = Colors.white.withValues(alpha: 0.5));
    } else {
      final stripe = Paint()..color = accent.withValues(alpha: 0.5)..strokeCap = StrokeCap.round..strokeWidth = w*0.016;
      for (int i=0;i<3;i++){ final y=eggRect.top+eggRect.height*(0.36+i*0.15); canvas.drawLine(Offset(eggRect.left+w*0.06,y), Offset(eggRect.right-w*0.06,y-w*0.01), stripe);} 
      canvas.drawOval(Rect.fromCenter(center: Offset(eggRect.center.dx, eggRect.bottom-eggRect.height*0.1), width: eggRect.width*0.6, height: eggRect.height*0.12), Paint()..color = const Color(0xFF7BA06A).withValues(alpha: 0.25));
    }
    canvas.drawOval(Rect.fromCenter(center: Offset(eggRect.left + eggRect.width*0.33, eggRect.top + eggRect.height*0.24), width: eggRect.width*0.16, height: eggRect.height*0.22), Paint()..color = Colors.white.withValues(alpha: 0.22));
    canvas.restore();
  }

  void _drawHatchling(Canvas canvas, Size size, Offset c, RRect rrect, Rect eggRect) {
    final w = size.width;
    // bottom shell
    Color shell = switch (species){ PetSpecies.redPanda => const Color(0xFFFFF4EA), PetSpecies.forestFox => const Color(0xFFFFF6DF), PetSpecies.snowLeopard => const Color(0xFFEAF6FB), PetSpecies.ironBear => const Color(0xFFDDE6EC)};
    canvas.save();
    canvas.clipRect(Rect.fromLTRB(eggRect.left - 10, eggRect.center.dy + w*0.015, eggRect.right + 10, eggRect.bottom + 10));
    canvas.drawRRect(rrect, Paint()..color = shell);
    canvas.restore();
    // crack edge
    final crack = Paint()..color = shell..style = PaintingStyle.stroke..strokeWidth = w*0.022..strokeCap = StrokeCap.round..strokeJoin = StrokeJoin.round;
    final zig = Path()..moveTo(eggRect.left + w*0.04, eggRect.center.dy + w*0.01);
    for (final p in [Offset(0.12,-0.03), Offset(0.22,0.025), Offset(0.33,-0.03), Offset(0.45,0.02), Offset(0.58,-0.025), Offset(0.7,0.02)]) {
      zig.lineTo(eggRect.left + eggRect.width*p.dx, eggRect.center.dy + w*p.dy);
    }
    zig.lineTo(eggRect.right - w*0.04, eggRect.center.dy);
    canvas.drawPath(zig, crack);
    // cute head peeking
    final headC = Offset(c.dx, eggRect.top + eggRect.height * 0.34);
    _drawCuteHead(canvas, size, headC, scale: 0.6, hatchling: true);
    // paws on rim
    for (final sign in [-1.0, 1.0]) {
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(c.dx + sign*w*0.1, eggRect.center.dy + w*0.005), width: w*0.055, height: w*0.04), Radius.circular(w*0.02)), Paint()..color = furLight);
    }
  }

  void _drawHabitatBase(Canvas canvas, Size size, Offset c, {bool glow = false}) {
    final w = size.width;
    final baseY = c.dy + w * 0.3;
    final meadow = Paint()..color = isDark ? const Color(0xFF2C4A38) : const Color(0xFFC9E6BC);
    canvas.drawOval(Rect.fromCenter(center: Offset(c.dx, baseY), width: w * 0.6, height: w * 0.17), meadow);
    final grass = Paint()..color = isDark ? const Color(0xFF4A7A54) : const Color(0xFF8FC27A);
    for (int i = -4; i <= 4; i++) {
      final x = c.dx + i * w * 0.055;
      final blade = Path()..moveTo(x, baseY - w*0.015)..quadraticBezierTo(x + w*0.01, baseY - w*0.05, x + (i.isEven?1:-1)*w*0.015, baseY - w*0.055)..quadraticBezierTo(x - w*0.005, baseY - w*0.045, x, baseY - w*0.015);
      canvas.drawPath(blade, grass);
    }
    if (glow) {
      canvas.drawOval(Rect.fromCenter(center: Offset(c.dx, baseY - w*0.03), width: w*0.46, height: w*0.12), Paint()..color = const Color(0xFF58B37C).withValues(alpha: 0.14));
    }
  }

  void _drawCuteCreature(Canvas canvas, Size size, Offset c, {required bool juvenile}) {
    final w = size.width;
    final scale = juvenile ? 0.9 : 1.0;
    final bodyC = Offset(c.dx, c.dy + w * 0.1);
    // tail
    _drawTail(canvas, size, bodyC, scale);
    // body (round and chubby)
    final bodyR = w * 0.17 * scale;
    canvas.drawCircle(Offset(bodyC.dx, bodyC.dy + w*0.02), bodyR, Paint()..color = fur);
    canvas.drawOval(Rect.fromCenter(center: Offset(bodyC.dx, bodyC.dy + w*0.06*scale), width: bodyR*1.1, height: bodyR*0.9), Paint()..color = furLight);
    // feet
    for (final sign in [-1.0, 1.0]) {
      canvas.drawOval(Rect.fromCenter(center: Offset(bodyC.dx + sign*w*0.09*scale, bodyC.dy + w*0.18*scale), width: w*0.075*scale, height: w*0.05*scale), Paint()..color = furLight);
    }
    // head
    _drawCuteHead(canvas, size, Offset(c.dx, c.dy - w*0.06), scale: 0.78*scale, hatchling: false, awakened: !juvenile);
  }

  void _drawCuteHead(Canvas canvas, Size size, Offset c, {double scale = 1.0, bool hatchling = false, bool awakened = false}) {
    final s = size.width * scale;
    // ears
    if (species == PetSpecies.forestFox) {
      for (final sign in [-1.0, 1.0]) {
        final ear = Path()..moveTo(c.dx + sign*s*0.18, c.dy - s*0.08)..quadraticBezierTo(c.dx + sign*s*0.28, c.dy - s*0.34, c.dx + sign*s*0.34, c.dy - s*0.06)..quadraticBezierTo(c.dx + sign*s*0.26, c.dy - s*0.02, c.dx + sign*s*0.18, c.dy - s*0.08);
        canvas.drawPath(ear, Paint()..color = fur);
        final inner = Path()..moveTo(c.dx + sign*s*0.22, c.dy - s*0.1)..quadraticBezierTo(c.dx + sign*s*0.27, c.dy - s*0.26, c.dx + sign*s*0.3, c.dy - s*0.09)..close();
        canvas.drawPath(inner, Paint()..color = furLight.withValues(alpha: 0.9));
      }
    } else {
      for (final sign in [-1.0, 1.0]) {
        final ec = Offset(c.dx + sign*s*0.24, c.dy - s*0.18);
        canvas.drawCircle(ec, s*0.12, Paint()..color = fur);
        canvas.drawCircle(ec, s*0.07, Paint()..color = furLight.withValues(alpha: species == PetSpecies.snowLeopard ? 0.95 : 0.85));
      }
    }
    // head base
    final headR = s * 0.34;
    canvas.drawCircle(c, headR, Paint()..color = fur);
    // face markings
    if (species == PetSpecies.redPanda) {
      canvas.drawOval(Rect.fromCenter(center: c.translate(-s*0.14, -s*0.02), width: s*0.16, height: s*0.14), Paint()..color = furDark.withValues(alpha: 0.35));
      canvas.drawOval(Rect.fromCenter(center: c.translate(s*0.14, -s*0.02), width: s*0.16, height: s*0.14), Paint()..color = furDark.withValues(alpha: 0.35));
      canvas.drawOval(Rect.fromCenter(center: c.translate(0, s*0.14), width: s*0.26, height: s*0.18), Paint()..color = furLight);
    } else if (species == PetSpecies.forestFox) {
      canvas.drawOval(Rect.fromCenter(center: c.translate(0, s*0.12), width: s*0.28, height: s*0.2), Paint()..color = furLight);
      canvas.drawCircle(c.translate(-s*0.14, s*0.05), s*0.08, Paint()..color = furLight.withValues(alpha: 0.9));
      canvas.drawCircle(c.translate(s*0.14, s*0.05), s*0.08, Paint()..color = furLight.withValues(alpha: 0.9));
    } else if (species == PetSpecies.snowLeopard) {
      canvas.drawOval(Rect.fromCenter(center: c.translate(0, s*0.13), width: s*0.28, height: s*0.18), Paint()..color = furLight);
      final spot = Paint()..color = furDark.withValues(alpha: 0.35)..style = PaintingStyle.stroke..strokeWidth = s*0.012;
      for (final off in [Offset(-0.18,-0.12), Offset(0.17,-0.13), Offset(0.0,-0.2)]) { canvas.drawCircle(c + Offset(off.dx*s, off.dy*s), s*0.03, spot);} 
    } else {
      canvas.drawOval(Rect.fromCenter(center: c.translate(0, s*0.12), width: s*0.24, height: s*0.16), Paint()..color = furLight);
    }
    // eyes (big cute)
    for (final sign in [-1.0, 1.0]) {
      final ec = c.translate(sign * s * 0.13, -s * 0.01);
      canvas.drawOval(Rect.fromCenter(center: ec, width: s*0.12, height: s*0.14), Paint()..color = const Color(0xFF1E2328));
      canvas.drawCircle(ec.translate(-s*0.02, -s*0.025), s*0.028, Paint()..color = Colors.white);
      canvas.drawCircle(ec.translate(s*0.015, s*0.012), s*0.012, Paint()..color = Colors.white.withValues(alpha: 0.85));
    }
    // blush
    canvas.drawOval(Rect.fromCenter(center: c.translate(-s*0.21, s*0.09), width: s*0.09, height: s*0.045), Paint()..color = blush.withValues(alpha: 0.28));
    canvas.drawOval(Rect.fromCenter(center: c.translate(s*0.21, s*0.09), width: s*0.09, height: s*0.045), Paint()..color = blush.withValues(alpha: 0.28));
    // nose + smile
    canvas.drawOval(Rect.fromCenter(center: c.translate(0, s*0.105), width: s*0.045, height: s*0.03), Paint()..color = furDark.withValues(alpha: 0.85));
    final mouth = Paint()..color = furDark.withValues(alpha: 0.75)..style = PaintingStyle.stroke..strokeWidth = s*0.012..strokeCap = StrokeCap.round;
    if (hatchling) {
      canvas.drawArc(Rect.fromCenter(center: c.translate(0, s*0.14), width: s*0.07, height: s*0.04), 0.1*math.pi, 0.8*math.pi, false, mouth);
    } else {
      canvas.drawArc(Rect.fromCenter(center: c.translate(-s*0.03, s*0.135), width: s*0.06, height: s*0.035), 0.05*math.pi, 0.9*math.pi, false, mouth);
      canvas.drawArc(Rect.fromCenter(center: c.translate(s*0.03, s*0.135), width: s*0.06, height: s*0.035), 0.05*math.pi, 0.9*math.pi, false, mouth);
    }
    if (awakened) {
      // leaf sprout
      _leaf(canvas, Offset(c.dx + s*0.02, c.dy - s*0.34), s*0.08, 0.25, Paint()..color = const Color(0xFF58B37C));
      // collar
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(c.dx, c.dy + s*0.28), width: s*0.26, height: s*0.06), Radius.circular(s*0.03)), Paint()..color = const Color(0xFF58B37C));
      canvas.drawCircle(Offset(c.dx, c.dy + s*0.28), s*0.018, Paint()..color = const Color(0xFFE8FFF2));
    }
  }

  void _drawTail(Canvas canvas, Size size, Offset bodyC, double scale) {
    final w = size.width;
    final s = w * scale;
    switch (species) {
      case PetSpecies.redPanda:
        final path = Path()..moveTo(bodyC.dx + s*0.12, bodyC.dy)..quadraticBezierTo(bodyC.dx + s*0.32, bodyC.dy - s*0.06, bodyC.dx + s*0.26, bodyC.dy - s*0.22);
        canvas.drawPath(path, Paint()..color = fur..style = PaintingStyle.stroke..strokeCap = StrokeCap.round..strokeWidth = s*0.09);
        for (double t in [0.25,0.5,0.75]) { canvas.drawCircle(Offset(bodyC.dx + s*(0.16+t*0.1), bodyC.dy - s*t*0.18), s*0.028, Paint()..color = furLight.withValues(alpha: 0.9)); }
        break;
      case PetSpecies.forestFox:
        final path = Path()..moveTo(bodyC.dx + s*0.12, bodyC.dy + s*0.02)..quadraticBezierTo(bodyC.dx + s*0.34, bodyC.dy + s*0.02, bodyC.dx + s*0.28, bodyC.dy - s*0.14);
        canvas.drawPath(path, Paint()..color = fur..style = PaintingStyle.stroke..strokeCap = StrokeCap.round..strokeWidth = s*0.095);
        canvas.drawCircle(Offset(bodyC.dx + s*0.28, bodyC.dy - s*0.15), s*0.045, Paint()..color = furLight);
        break;
      case PetSpecies.snowLeopard:
        final path = Path()..moveTo(bodyC.dx + s*0.11, bodyC.dy + s*0.02)..quadraticBezierTo(bodyC.dx + s*0.36, bodyC.dy + s*0.12, bodyC.dx + s*0.3, bodyC.dy - s*0.08);
        canvas.drawPath(path, Paint()..color = fur..style = PaintingStyle.stroke..strokeCap = StrokeCap.round..strokeWidth = s*0.07);
        for (int i=0;i<4;i++){ canvas.drawCircle(Offset(bodyC.dx + s*(0.18+i*0.04), bodyC.dy + s*(0.03-i*0.02)), s*0.015, Paint()..color = furDark.withValues(alpha: 0.45)); }
        break;
      case PetSpecies.ironBear:
        canvas.drawCircle(Offset(bodyC.dx + s*0.16, bodyC.dy - s*0.02), s*0.04, Paint()..color = furDark.withValues(alpha: 0.7));
        break;
    }
  }

  void _drawAwakenedFx(Canvas canvas, Size size, Offset c) {
    final w = size.width;
    final colors = [const Color(0xFFFFE8A3), const Color(0xFF58B37C), const Color(0xFFBFF3D8)];
    for (int i = 0; i < 6; i++) {
      final a = (i / 6.0) * math.pi * 2;
      final r = w * 0.34;
      final p = Offset(c.dx + math.cos(a) * r, c.dy + math.sin(a) * r * 0.8 - w * 0.08);
      canvas.drawCircle(p, w * 0.012, Paint()..color = colors[i % colors.length].withValues(alpha: 0.7));
    }
  }

  @override
  bool shouldRepaint(covariant _CompanionPainter oldDelegate) {
    return oldDelegate.pet != pet || oldDelegate.isFeeding != isFeeding || oldDelegate.isEvolving != isEvolving || oldDelegate.isDark != isDark;
  }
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
          pet: Pet(id: 'face_${species.id}', name: species.name, species: species, level: 4),
          size: size,
        ),
      ),
    );
  }
}
