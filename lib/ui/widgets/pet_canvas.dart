import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../models/pet.dart';
import '../../core/constants/game_constants.dart';
import '../../core/theme/game_theme.dart';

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
    final isEgg = pet.petStage == PetStage.egg;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _CompanionPainter(
          species: pet.species,
          isEgg: isEgg,
          progress: pet.progressToNextLevel,
          animSeed: pet.level + pet.currentXp,
          isFeeding: isFeeding,
          isDark: Theme.of(context).brightness == Brightness.dark,
        ),
      ),
    );
  }
}

class _CompanionPainter extends CustomPainter {
  final PetSpecies species;
  final bool isEgg;
  final double progress;
  final int animSeed;
  final bool isFeeding;
  final bool isDark;

  _CompanionPainter({
    required this.species,
    required this.isEgg,
    required this.progress,
    required this.animSeed,
    required this.isFeeding,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    if (isEgg) {
      _paintEggHabitat(canvas, size, center);
      return;
    }
    _paintCompanionHead(canvas, size, center, species);
  }

  void _paintEggHabitat(Canvas canvas, Size size, Offset center) {
    final ringRect = Rect.fromCircle(center: center, radius: size.width * 0.45);
    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..color = isDark ? const Color(0xFF23312A) : const Color(0xFFE2DFD7);
    canvas.drawArc(ringRect, -math.pi / 2, math.pi * 2, false, trackPaint);
    final progressPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 6
      ..color = const Color(0xFF58B37C);
    canvas.drawArc(ringRect, -math.pi / 2, math.pi * 2 * progress.clamp(0.0, 1.0), false, progressPaint);

    // ambient particles
    final rand = math.Random(animSeed);
    final particlePaint = Paint()..color = const Color(0xFF58B37C).withValues(alpha: isDark ? 0.22 : 0.18);
    for (int i = 0; i < 10; i++) {
      final a = rand.nextDouble() * math.pi * 2;
      final r = size.width * (0.18 + rand.nextDouble() * 0.2);
      final p = Offset(center.dx + math.cos(a) * r, center.dy + math.sin(a) * r * 0.8 - size.height * 0.05);
      canvas.drawCircle(p, size.width * (0.008 + rand.nextDouble() * 0.008), particlePaint);
    }

    // twigs
    final twigPaint = Paint()
      ..color = const Color(0xFF7A4E2D)
      ..strokeWidth = size.width * 0.03
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final baseY = center.dy + size.height * 0.18;
    final p1 = Path()
      ..moveTo(center.dx - size.width * 0.18, baseY)
      ..quadraticBezierTo(center.dx, baseY + size.height * 0.05, center.dx + size.width * 0.18, baseY - size.height * 0.01);
    final p2 = Path()
      ..moveTo(center.dx - size.width * 0.16, baseY - size.height * 0.01)
      ..quadraticBezierTo(center.dx, baseY + size.height * 0.06, center.dx + size.width * 0.16, baseY);
    canvas.drawPath(p1, twigPaint);
    canvas.drawPath(p2, twigPaint..strokeWidth = size.width * 0.022);

    // egg body
    final eggRect = Rect.fromCenter(center: Offset(center.dx, center.dy + size.height * 0.03), width: size.width * 0.34, height: size.height * 0.44);
    final eggRRect = RRect.fromRectAndRadius(eggRect, Radius.circular(size.width * 0.17));
    final eggPaint = Paint()..color = const Color(0xFF2B3336);
    canvas.drawRRect(eggRRect, eggPaint);
    final clipPath = Path()..addRRect(eggRRect);
    canvas.save();
    canvas.clipPath(clipPath);
    final bandPaint = Paint()..color = const Color(0xFF667176).withValues(alpha: 0.55);
    for (int i = -2; i <= 3; i++) {
      final y = eggRect.top + eggRect.height * (0.2 + i * 0.18);
      final path = Path()
        ..moveTo(eggRect.left - 10, y)
        ..quadraticBezierTo(eggRect.center.dx, y + size.height * 0.03, eggRect.right + 10, y - size.height * 0.01);
      canvas.drawPath(path, bandPaint..style = PaintingStyle.stroke..strokeWidth = size.width * 0.022);
    }
    final speckPaint = Paint()..color = const Color(0xFF8A979D).withValues(alpha: 0.5);
    for (int i = 0; i < 18; i++) {
      final dx = eggRect.left + rand.nextDouble() * eggRect.width;
      final dy = eggRect.top + rand.nextDouble() * eggRect.height;
      canvas.drawCircle(Offset(dx, dy), size.width * 0.008, speckPaint);
    }
    final highlight = Paint()..color = Colors.white.withValues(alpha: 0.12);
    canvas.drawOval(Rect.fromCenter(center: Offset(eggRect.left + eggRect.width * 0.32, eggRect.top + eggRect.height * 0.28), width: eggRect.width * 0.18, height: eggRect.height * 0.28), highlight);
    canvas.restore();
  }

  void _paintCompanionHead(Canvas canvas, Size size, Offset center, PetSpecies sp) {
    switch (sp) {
      case PetSpecies.redPanda:
        _paintRedPanda(canvas, size, center);
        break;
      case PetSpecies.forestFox:
        _paintForestFox(canvas, size, center);
        break;
      case PetSpecies.snowLeopard:
        _paintSnowLeopard(canvas, size, center);
        break;
      case PetSpecies.ironBear:
        _paintIronBear(canvas, size, center);
        break;
    }
  }

  void _drawEyes(Canvas canvas, Offset left, Offset right, double r, Color eyeColor, {bool round = true}) {
    final p = Paint()..color = eyeColor;
    if (round) {
      canvas.drawCircle(left, r, p);
      canvas.drawCircle(right, r, p);
      final shine = Paint()..color = Colors.white.withValues(alpha: 0.9);
      canvas.drawCircle(Offset(left.dx - r * 0.35, left.dy - r * 0.35), r * 0.28, shine);
      canvas.drawCircle(Offset(right.dx - r * 0.35, right.dy - r * 0.35), r * 0.28, shine);
    } else {
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: left, width: r * 1.8, height: r * 2.2), Radius.circular(r)), p);
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: right, width: r * 1.8, height: r * 2.2), Radius.circular(r)), p);
    }
  }

  void _paintRedPanda(Canvas canvas, Size size, Offset c) {
    final s = size.width;
    // ears
    final earPaint = Paint()..color = const Color(0xFFC86446);
    final tipPaint = Paint()..color = const Color(0xFFF4EAE1);
    for (final sign in [-1.0, 1.0]) {
      final ear = Path()
        ..moveTo(c.dx + sign * s * 0.18, c.dy - s * 0.22)
        ..lineTo(c.dx + sign * s * 0.32, c.dy - s * 0.42)
        ..lineTo(c.dx + sign * s * 0.38, c.dy - s * 0.18)
        ..close();
      canvas.drawPath(ear, earPaint);
      final tip = Path()
        ..moveTo(c.dx + sign * s * 0.25, c.dy - s * 0.30)
        ..lineTo(c.dx + sign * s * 0.32, c.dy - s * 0.42)
        ..lineTo(c.dx + sign * s * 0.34, c.dy - s * 0.28)
        ..close();
      canvas.drawPath(tip, tipPaint);
    }
    // head
    canvas.drawOval(Rect.fromCenter(center: c.translate(0, s * 0.02), width: s * 0.72, height: s * 0.62), Paint()..color = const Color(0xFFC86446));
    // cheek/eye patches
    final patch = Paint()..color = const Color(0xFF3B2318);
    canvas.drawOval(Rect.fromCenter(center: c.translate(-s * 0.14, -s * 0.02), width: s * 0.18, height: s * 0.16), patch);
    canvas.drawOval(Rect.fromCenter(center: c.translate(s * 0.14, -s * 0.02), width: s * 0.18, height: s * 0.16), patch);
    // snout
    canvas.drawOval(Rect.fromCenter(center: c.translate(0, s * 0.12), width: s * 0.34, height: s * 0.22), Paint()..color = const Color(0xFFF4EAE1));
    _drawEyes(canvas, c.translate(-s * 0.14, -s * 0.02), c.translate(s * 0.14, -s * 0.02), s * 0.03, Colors.white);
    canvas.drawCircle(c.translate(0, s * 0.09), s * 0.018, Paint()..color = const Color(0xFF3B2318));
    final mouth = Paint()..color = const Color(0xFF3B2318)..style = PaintingStyle.stroke..strokeWidth = s * 0.012..strokeCap = StrokeCap.round;
    canvas.drawArc(Rect.fromCenter(center: c.translate(-s * 0.03, s * 0.13), width: s * 0.06, height: s * 0.04), 0, math.pi, false, mouth);
    canvas.drawArc(Rect.fromCenter(center: c.translate(s * 0.03, s * 0.13), width: s * 0.06, height: s * 0.04), 0, math.pi, false, mouth);
  }

  void _paintForestFox(Canvas canvas, Size size, Offset c) {
    final s = size.width;
    final headPaint = Paint()..color = const Color(0xFFD97F38);
    for (final sign in [-1.0, 1.0]) {
      final ear = Path()
        ..moveTo(c.dx + sign * s * 0.10, c.dy - s * 0.18)
        ..lineTo(c.dx + sign * s * 0.22, c.dy - s * 0.48)
        ..lineTo(c.dx + sign * s * 0.30, c.dy - s * 0.16)
        ..close();
      canvas.drawPath(ear, headPaint);
      canvas.drawPath(Path()
        ..moveTo(c.dx + sign * s * 0.16, c.dy - s * 0.24)
        ..lineTo(c.dx + sign * s * 0.22, c.dy - s * 0.44)
        ..lineTo(c.dx + sign * s * 0.26, c.dy - s * 0.22)
        ..close(), Paint()..color = const Color(0xFF5B3518));
    }
    final head = Path()
      ..moveTo(c.dx - s * 0.33, c.dy + s * 0.05)
      ..quadraticBezierTo(c.dx - s * 0.34, c.dy - s * 0.22, c.dx, c.dy - s * 0.26)
      ..quadraticBezierTo(c.dx + s * 0.34, c.dy - s * 0.22, c.dx + s * 0.33, c.dy + s * 0.05)
      ..quadraticBezierTo(c.dx, c.dy + s * 0.28, c.dx - s * 0.33, c.dy + s * 0.05)
      ..close();
    canvas.drawPath(head, headPaint);
    final cheek = Paint()..color = const Color(0xFFF5EDE3);
    canvas.drawOval(Rect.fromCenter(center: c.translate(-s * 0.12, s * 0.08), width: s * 0.2, height: s * 0.18), cheek);
    canvas.drawOval(Rect.fromCenter(center: c.translate(s * 0.12, s * 0.08), width: s * 0.2, height: s * 0.18), cheek);
    canvas.drawOval(Rect.fromCenter(center: c.translate(0, s * 0.13), width: s * 0.22, height: s * 0.16), cheek);
    _drawEyes(canvas, c.translate(-s * 0.11, -s * 0.02), c.translate(s * 0.11, -s * 0.02), s * 0.032, const Color(0xFF2B211C));
    canvas.drawCircle(c.translate(0, s * 0.1), s * 0.017, Paint()..color = const Color(0xFF2B211C));
  }

  void _paintSnowLeopard(Canvas canvas, Size size, Offset c) {
    final s = size.width;
    final base = Paint()..color = const Color(0xFF90A4AE);
    for (final sign in [-1.0, 1.0]) {
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: c.translate(sign * s * 0.23, -s * 0.26), width: s * 0.18, height: s * 0.16), Radius.circular(s * 0.06)), base);
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: c.translate(sign * s * 0.23, -s * 0.26), width: s * 0.1, height: s * 0.09), Radius.circular(s * 0.04)), Paint()..color = const Color(0xFFCFD8DC));
    }
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: c.translate(0, s * 0.02), width: s * 0.7, height: s * 0.6), Radius.circular(s * 0.22)), base);
    final muzzle = Paint()..color = const Color(0xFFF2F7FA);
    canvas.drawOval(Rect.fromCenter(center: c.translate(0, s * 0.13), width: s * 0.34, height: s * 0.22), muzzle);
    final spot = Paint()..color = const Color(0xFF546E7A).withValues(alpha: 0.7)..style = PaintingStyle.stroke..strokeWidth = s * 0.012;
    for (final off in [Offset(-s * 0.22, -s * 0.08), Offset(s * 0.2, -s * 0.1), Offset(-s * 0.05, -s * 0.18), Offset(s * 0.06, -s * 0.17)]) {
      canvas.drawCircle(c + off, s * 0.03, spot);
    }
    _drawEyes(canvas, c.translate(-s * 0.13, -s * 0.01), c.translate(s * 0.13, -s * 0.01), s * 0.03, const Color(0xFF263238));
    canvas.drawCircle(c.translate(0, s * 0.1), s * 0.016, Paint()..color = const Color(0xFF455A64));
  }

  void _paintIronBear(Canvas canvas, Size size, Offset c) {
    final s = size.width;
    final base = Paint()..color = const Color(0xFF606C76);
    for (final sign in [-1.0, 1.0]) {
      canvas.drawCircle(c.translate(sign * s * 0.24, -s * 0.24), s * 0.1, base);
      canvas.drawCircle(c.translate(sign * s * 0.24, -s * 0.24), s * 0.055, Paint()..color = const Color(0xFF7A8792));
    }
    canvas.drawCircle(c.translate(0, s * 0.02), s * 0.32, base);
    canvas.drawOval(Rect.fromCenter(center: c.translate(0, s * 0.12), width: s * 0.3, height: s * 0.22), Paint()..color = const Color(0xFF9AA5AE));
    _drawEyes(canvas, c.translate(-s * 0.11, -s * 0.02), c.translate(s * 0.11, -s * 0.02), s * 0.028, const Color(0xFF1F2933));
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: c.translate(0, s * 0.095), width: s * 0.06, height: s * 0.04), Radius.circular(s * 0.01)), Paint()..color = const Color(0xFF2E3943));
    final mouth = Paint()..color = const Color(0xFF2E3943)..style = PaintingStyle.stroke..strokeWidth = s * 0.012..strokeCap = StrokeCap.round;
    canvas.drawLine(c.translate(0, s * 0.115), c.translate(0, s * 0.145), mouth);
    canvas.drawArc(Rect.fromCenter(center: c.translate(-s * 0.03, s * 0.145), width: s * 0.06, height: s * 0.04), 0, math.pi, false, mouth);
    canvas.drawArc(Rect.fromCenter(center: c.translate(s * 0.03, s * 0.145), width: s * 0.06, height: s * 0.04), 0, math.pi, false, mouth);
  }

  @override
  bool shouldRepaint(covariant _CompanionPainter oldDelegate) {
    return oldDelegate.species != species ||
        oldDelegate.isEgg != isEgg ||
        oldDelegate.progress != progress ||
        oldDelegate.animSeed != animSeed ||
        oldDelegate.isFeeding != isFeeding ||
        oldDelegate.isDark != isDark;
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
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size / 2),
        child: PetCanvas(
          pet: Pet(id: 'face_${species.id}', name: species.name, species: species, level: 15),
          size: size,
        ),
      ),
    );
  }
}
