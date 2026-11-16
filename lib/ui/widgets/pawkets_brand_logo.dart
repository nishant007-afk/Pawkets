import 'package:flutter/material.dart';

/// The official brand insignia for Pawkets.
/// Displays a calm Botanical Sage-Pine squircle emblem featuring a clean
/// companion paw, organic botanical growth sprout, and soft habit star.
class PawketsBrandLogo extends StatelessWidget {
  final double size;
  final double? borderRadius;
  final bool showShadow;
  final Color? primaryColor;
  final Color? secondaryColor;
  final Color iconColor;

  const PawketsBrandLogo({
    super.key,
    this.size = 88.0,
    this.borderRadius,
    this.showShadow = true,
    this.primaryColor,
    this.secondaryColor,
    this.iconColor = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveRadius = borderRadius ?? (size * 0.25);
    final topColor = primaryColor ?? const Color(0xFF6CA17B);
    final botColor = secondaryColor ?? const Color(0xFF355D41);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(effectiveRadius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [topColor, botColor],
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.28),
          width: size > 40 ? 1.5 : 1.0,
        ),
        boxShadow: showShadow
            ? [
                BoxShadow(
                  color: const Color(0xFF355D41).withValues(alpha: 0.25),
                  blurRadius: size * 0.28,
                  offset: Offset(0, size * 0.10),
                ),
              ]
            : null,
      ),
      child: Center(
        child: CustomPaint(
          size: Size(size, size),
          painter: _PawketsPawSproutBadgePainter(emblemColor: iconColor),
        ),
      ),
    );
  }
}

class _PawketsPawSproutBadgePainter extends CustomPainter {
  final Color emblemColor;

  const _PawketsPawSproutBadgePainter({required this.emblemColor});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          Colors.white.withValues(alpha: 0.25),
          Colors.white.withValues(alpha: 0.0),
        ],
      ).createShader(
        Rect.fromCircle(
          center: Offset(w * 0.50, h * 0.42),
          radius: w * 0.45,
        ),
      );
    canvas.drawCircle(Offset(w * 0.50, h * 0.42), w * 0.45, glowPaint);

    final fillPaint = Paint()
      ..color = emblemColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    // Main Central Paw Pad
    final mainPad = Path()
      ..moveTo(w * 0.50, h * 0.56)
      ..cubicTo(w * 0.62, h * 0.54, w * 0.74, h * 0.62, w * 0.73, h * 0.74)
      ..cubicTo(w * 0.72, h * 0.83, w * 0.60, h * 0.86, w * 0.50, h * 0.84)
      ..cubicTo(w * 0.40, h * 0.86, w * 0.28, h * 0.83, w * 0.27, h * 0.74)
      ..cubicTo(w * 0.26, h * 0.62, w * 0.38, h * 0.54, w * 0.50, h * 0.56)
      ..close();
    canvas.drawPath(mainPad, fillPaint);

    // Four Toe Beans
    void drawToe(double cx, double cy, double angle, double tw, double th) {
      canvas.save();
      canvas.translate(w * cx, h * cy);
      canvas.rotate(angle);
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: w * tw, height: h * th),
        fillPaint,
      );
      canvas.restore();
    }

    drawToe(0.26, 0.49, -0.35, 0.12, 0.17);
    drawToe(0.41, 0.43, -0.10, 0.13, 0.19);
    drawToe(0.59, 0.43, 0.10, 0.13, 0.19);
    drawToe(0.74, 0.49, 0.35, 0.12, 0.17);

    // Botanical Habit Growth Sprout
    final stemPaint = Paint()
      ..color = const Color(0xFF73A983)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.045
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;

    final stemPath = Path()
      ..moveTo(w * 0.50, h * 0.43)
      ..quadraticBezierTo(w * 0.48, h * 0.32, w * 0.50, h * 0.20);
    canvas.drawPath(stemPath, stemPaint);

    final leftLeafPaint = Paint()
      ..color = const Color(0xFFA7CCB2)
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    final leftLeaf = Path()
      ..moveTo(w * 0.50, h * 0.27)
      ..cubicTo(w * 0.40, h * 0.26, w * 0.34, h * 0.20, w * 0.36, h * 0.15)
      ..cubicTo(w * 0.45, h * 0.16, w * 0.50, h * 0.22, w * 0.50, h * 0.27)
      ..close();
    canvas.drawPath(leftLeaf, leftLeafPaint);

    final rightLeafPaint = Paint()
      ..color = const Color(0xFFE5BA5C)
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    final rightLeaf = Path()
      ..moveTo(w * 0.50, h * 0.25)
      ..cubicTo(w * 0.59, h * 0.23, w * 0.65, h * 0.17, w * 0.63, h * 0.12)
      ..cubicTo(w * 0.54, h * 0.13, w * 0.50, h * 0.19, w * 0.50, h * 0.25)
      ..close();
    canvas.drawPath(rightLeaf, rightLeafPaint);

    // Sparkle Star
    final starPaint = Paint()
      ..color = const Color(0xFFFDF6E3)
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    final starPath = Path();
    final sx = w * 0.82;
    final sy = h * 0.18;
    final sr = w * 0.065;
    starPath.moveTo(sx, sy - sr);
    starPath.quadraticBezierTo(sx, sy, sx + sr, sy);
    starPath.quadraticBezierTo(sx, sy, sx, sy + sr);
    starPath.quadraticBezierTo(sx, sy, sx - sr, sy);
    starPath.quadraticBezierTo(sx, sy, sx, sy - sr);
    starPath.close();
    canvas.drawPath(starPath, starPaint);
  }

  @override
  bool shouldRepaint(covariant _PawketsPawSproutBadgePainter oldDelegate) =>
      oldDelegate.emblemColor != emblemColor;
}
