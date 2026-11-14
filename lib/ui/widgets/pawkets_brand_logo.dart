import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Pawkets brand mark: pocket + paw + sprout emblem in a woodland squircle.
class PawketsBrandLogo extends StatelessWidget {
  final double size;
  final double? borderRadius;
  final bool showShadow;
  final Color backgroundColor;
  final Color pawColor;
  final Color? leafColor;
  final Color? accentColor;

  const PawketsBrandLogo({
    super.key,
    this.size = 88.0,
    this.borderRadius,
    this.showShadow = true,
    this.backgroundColor = const Color(0xFF163022),
    this.pawColor = const Color(0xFFF4EFE6),
    this.leafColor = const Color(0xFF74C69D),
    this.accentColor = const Color(0xFFE9C46A),
  });

  @override
  Widget build(BuildContext context) {
    final r = borderRadius ?? (size * 0.26);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(r),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1B4332), Color(0xFF163022), Color(0xFF0F291E)],
        ),
        border: Border.all(
          color: const Color(0xFFD8F3DC).withValues(alpha: 0.20),
          width: 1.5,
        ),
        boxShadow: showShadow
            ? [
                BoxShadow(
                  color: const Color(0xFF0F291E).withValues(alpha: 0.35),
                  blurRadius: size * 0.18,
                  offset: Offset(0, size * 0.06),
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(r - 1),
        child: Stack(
          children: [
            Positioned(
              left: size * 0.1,
              top: size * 0.08,
              child: Container(
                width: size * 0.36,
                height: size * 0.16,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(size),
                  color: Colors.white.withValues(alpha: 0.06),
                ),
              ),
            ),
            Center(
              child: CustomPaint(
                size: Size(size * 0.68, size * 0.68),
                painter: _PawketsEmblemPainter(
                  pocketColor: pawColor,
                  pawColor: const Color(0xFF52B788),
                  sproutColor: leafColor ?? const Color(0xFF74C69D),
                  sparkleColor: accentColor ?? const Color(0xFFE9C46A),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PawketsEmblemPainter extends CustomPainter {
  final Color pocketColor;
  final Color pawColor;
  final Color sproutColor;
  final Color sparkleColor;

  const _PawketsEmblemPainter({
    required this.pocketColor,
    required this.pawColor,
    required this.sproutColor,
    required this.sparkleColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Pocket body
    final pocket = Path()
      ..moveTo(w * 0.18, h * 0.34)
      ..quadraticBezierTo(w * 0.18, h * 0.22, w * 0.3, h * 0.26)
      ..lineTo(w * 0.7, h * 0.26)
      ..quadraticBezierTo(w * 0.82, h * 0.22, w * 0.82, h * 0.34)
      ..lineTo(w * 0.82, h * 0.62)
      ..quadraticBezierTo(w * 0.82, h * 0.86, w * 0.5, h * 0.88)
      ..quadraticBezierTo(w * 0.18, h * 0.86, w * 0.18, h * 0.62)
      ..close();
    canvas.drawPath(pocket, Paint()..color = pocketColor);

    // Pocket opening rim
    final rim = Path()
      ..moveTo(w * 0.22, h * 0.34)
      ..quadraticBezierTo(w * 0.5, h * 0.42, w * 0.78, h * 0.34)
      ..quadraticBezierTo(w * 0.8, h * 0.3, w * 0.76, h * 0.28)
      ..quadraticBezierTo(w * 0.5, h * 0.36, w * 0.24, h * 0.28)
      ..quadraticBezierTo(w * 0.2, h * 0.3, w * 0.22, h * 0.34);
    canvas.drawPath(rim, Paint()..color = const Color(0xFFE8E0D3));

    // Stitch line
    final stitch = Paint()
      ..color = const Color(0xFFD8CCBC)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.018
      ..strokeCap = StrokeCap.round;
    final stitchPath = Path()
      ..moveTo(w * 0.26, h * 0.7)
      ..quadraticBezierTo(w * 0.5, h * 0.82, w * 0.74, h * 0.7);
    canvas.drawPath(_dashPath(stitchPath, w * 0.035, w * 0.03), stitch);

    // Paw pad embossed in pocket
    final pawPaint = Paint()..color = pawColor;
    final padCenter = Offset(w * 0.5, h * 0.63);
    final pad = Path()
      ..moveTo(padCenter.dx, padCenter.dy + h * 0.075)
      ..cubicTo(
        padCenter.dx - w * 0.1,
        padCenter.dy + h * 0.055,
        padCenter.dx - w * 0.115,
        padCenter.dy - h * 0.01,
        padCenter.dx - w * 0.05,
        padCenter.dy - h * 0.03,
      )
      ..quadraticBezierTo(
        padCenter.dx,
        padCenter.dy - h * 0.05,
        padCenter.dx + w * 0.05,
        padCenter.dy - h * 0.03,
      )
      ..cubicTo(
        padCenter.dx + w * 0.115,
        padCenter.dy - h * 0.01,
        padCenter.dx + w * 0.1,
        padCenter.dy + h * 0.055,
        padCenter.dx,
        padCenter.dy + h * 0.075,
      )
      ..close();
    canvas.drawPath(pad, pawPaint);
    void toe(Offset c, double rw, double rh, double rot) {
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(rot);
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: rw, height: rh),
        pawPaint,
      );
      canvas.restore();
    }

    toe(Offset(w * 0.355, h * 0.50), w * 0.085, h * 0.11, -0.25);
    toe(Offset(w * 0.445, h * 0.445), w * 0.08, h * 0.115, -0.08);
    toe(Offset(w * 0.555, h * 0.445), w * 0.08, h * 0.115, 0.08);
    toe(Offset(w * 0.645, h * 0.50), w * 0.085, h * 0.11, 0.25);

    // Sprout peeking out
    final stem = Paint()
      ..color = const Color(0xFF52B788)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.03
      ..strokeCap = StrokeCap.round;
    final stemPath = Path()
      ..moveTo(w * 0.5, h * 0.27)
      ..quadraticBezierTo(w * 0.5, h * 0.17, w * 0.5, h * 0.1);
    canvas.drawPath(stemPath, stem);
    // leaves
    Path leaf(double cx, double cy, double s, bool left) {
      final dir = left ? -1.0 : 1.0;
      return Path()
        ..moveTo(cx, cy)
        ..quadraticBezierTo(
          cx + dir * s * 0.7,
          cy - s * 0.5,
          cx + dir * s * 0.9,
          cy - s * 0.15,
        )
        ..quadraticBezierTo(cx + dir * s * 0.45, cy + s * 0.05, cx, cy)
        ..close();
    }

    canvas.drawPath(
      leaf(w * 0.5, h * 0.16, w * 0.16, true),
      Paint()..color = sproutColor,
    );
    canvas.drawPath(
      leaf(w * 0.5, h * 0.12, w * 0.14, false),
      Paint()..color = const Color(0xFF52B788),
    );

    // sparkles
    void sparkle(Offset c, double s) {
      final p = Paint()..color = sparkleColor;
      final path = Path();
      for (int i = 0; i < 4; i++) {
        final a = i * math.pi / 2;
        final r1 = s, r2 = s * 0.35;
        final a2 = a + math.pi / 4;
        final p1 = Offset(c.dx + math.cos(a) * r1, c.dy + math.sin(a) * r1);
        final p2 = Offset(c.dx + math.cos(a2) * r2, c.dy + math.sin(a2) * r2);
        if (i == 0)
          path.moveTo(p1.dx, p1.dy);
        else
          path.lineTo(p1.dx, p1.dy);
        path.lineTo(p2.dx, p2.dy);
      }
      path.close();
      canvas.drawPath(path, p);
    }

    sparkle(Offset(w * 0.33, h * 0.14), w * 0.028);
    sparkle(Offset(w * 0.68, h * 0.18), w * 0.022);
  }

  Path _dashPath(Path source, double dash, double gap) {
    final out = Path();
    for (final metric in source.computeMetrics()) {
      double dist = 0;
      while (dist < metric.length) {
        final next = math.min(dist + dash, metric.length);
        out.addPath(metric.extractPath(dist, next), Offset.zero);
        dist = next + gap;
      }
    }
    return out;
  }

  @override
  bool shouldRepaint(covariant _PawketsEmblemPainter oldDelegate) => false;
}
