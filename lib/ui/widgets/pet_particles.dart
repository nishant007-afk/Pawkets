import 'dart:math' as math;

import 'package:flutter/material.dart';

class PetParticle {
  double x = 0;
  double y = 0;
  double alpha = 1.0;
  final double angle;
  final double speed;
  double rotation;
  final double rotationSpeed;
  final double size;
  final Color color;
  final bool isLeaf;

  PetParticle({
    required this.angle,
    required this.speed,
    required this.rotation,
    required this.rotationSpeed,
    required this.size,
    required this.color,
    required this.isLeaf,
  });

  /// Advance particle position with gravity pulling downward.
  void update(double dt) {
    x += math.cos(angle) * speed * dt;
    y += math.sin(angle) * speed * dt + 12.0 * dt * dt; // gravity
    rotation += rotationSpeed * dt;
  }

  /// Emit a burst of particles from the tap point.
  ///
  /// [count] is clamped to 6–10 for a satisfying burst.  Half are leaves,
  /// half are stars, drawn in alternating GameTheme colours.
  static List<PetParticle> emit({
    required Color secondaryColor,
    required Color accentGold,
    required Color primary,
    int count = 8,
  }) {
    final clamped = count.clamp(6, 10);
    final rng = math.Random();
    final particles = <PetParticle>[];
    for (int i = 0; i < clamped; i++) {
      final angle = rng.nextDouble() * 2 * math.pi;
      final speed = 40.0 + rng.nextDouble() * 60.0;
      particles.add(
        PetParticle(
          angle: angle,
          speed: speed,
          rotation: rng.nextDouble() * 2 * math.pi,
          rotationSpeed: (rng.nextDouble() - 0.5) * 4,
          size: 3.0 + rng.nextDouble() * 4.0,
          color: [secondaryColor, accentGold, primary][rng.nextInt(3)],
          isLeaf: i.isEven,
        ),
      );
    }
    return particles;
  }
}

class PetParticlePainter extends CustomPainter {
  final List<PetParticle> particles;
  final double centerX;
  final double centerY;

  PetParticlePainter({
    required this.particles,
    required this.centerX,
    required this.centerY,
  });

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in particles) {
      if (p.alpha <= 0) continue;
      final paint = Paint()
        ..color = p.color.withValues(alpha: p.alpha)
        ..style = PaintingStyle.fill;
      canvas.save();
      canvas.translate(centerX + p.x, centerY + p.y);
      canvas.rotate(p.rotation);

      if (p.isLeaf) {
        _drawLeaf(canvas, p.size, paint);
      } else {
        _drawStar(canvas, p.size, paint);
      }

      canvas.restore();
    }
  }

  /// Simple pointed leaf shape.
  void _drawLeaf(Canvas canvas, double s, Paint paint) {
    final path = Path()
      ..moveTo(0, -s)
      ..quadraticBezierTo(s * 0.7, -s * 0.25, s * 0.4, s * 0.5)
      ..quadraticBezierTo(0, s * 0.9, -s * 0.4, s * 0.5)
      ..quadraticBezierTo(-s * 0.7, -s * 0.25, 0, -s)
      ..close();
    canvas.drawPath(path, paint);
  }

  /// Simple 4-point star shape.
  void _drawStar(Canvas canvas, double s, Paint paint) {
    final path = Path();
    const points = 4;
    final outer = s;
    final inner = s * 0.4;
    for (var i = 0; i < points * 2; i++) {
      final r = i.isEven ? outer : inner;
      final a = i * math.pi / points - math.pi / 2;
      final offset = Offset(r * math.cos(a), r * math.sin(a));
      if (i == 0) {
        path.moveTo(offset.dx, offset.dy);
      } else {
        path.lineTo(offset.dx, offset.dy);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant PetParticlePainter oldDelegate) => true;
}
