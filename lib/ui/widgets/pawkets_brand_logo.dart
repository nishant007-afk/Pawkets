import 'package:flutter/material.dart';

/// The official brand insignia for Pawkets.
/// Displays an iconic woodland Paw + Leaf Sprout Emblem:
/// a fresh forest emerald squircle badge featuring a clean vector companion paw
/// with an organic botanical growth sprout and sparkling habit star.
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
    final topColor = primaryColor ?? const Color(0xFFD4653D);
    final botColor = secondaryColor ?? const Color(0xFFA64420);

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
                  color: const Color(0xFFA64420).withValues(alpha: 0.28),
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

    // 1. Soft radial ambient highlight in top-center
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

    // 2. Main Central Paw Pad (Kidney bean/heart curve)
    final mainPad = Path();
    mainPad.moveTo(w * 0.50, h * 0.56);
    mainPad.cubicTo(w * 0.62, h * 0.54, w * 0.74, h * 0.62, w * 0.73, h * 0.74);
    mainPad.cubicTo(w * 0.72, h * 0.83, w * 0.60, h * 0.86, w * 0.50, h * 0.84);
    mainPad.cubicTo(w * 0.40, h * 0.86, w * 0.28, h * 0.83, w * 0.27, h * 0.74);
    mainPad.cubicTo(w * 0.26, h * 0.62, w * 0.38, h * 0.54, w * 0.50, h * 0.56);
    mainPad.close();
    canvas.drawPath(mainPad, fillPaint);

    // 3. Four Toe Beans
    // Toe 1 (Far Left)
    canvas.save();
    canvas.translate(w * 0.26, h * 0.49);
    canvas.rotate(-0.35);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: w * 0.12, height: h * 0.17),
      fillPaint,
    );
    canvas.restore();

    // Toe 2 (Center-Left)
    canvas.save();
    canvas.translate(w * 0.41, h * 0.43);
    canvas.rotate(-0.10);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: w * 0.13, height: h * 0.19),
      fillPaint,
    );
    canvas.restore();

    // Toe 3 (Center-Right)
    canvas.save();
    canvas.translate(w * 0.59, h * 0.43);
    canvas.rotate(0.10);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: w * 0.13, height: h * 0.19),
      fillPaint,
    );
    canvas.restore();

    // Toe 4 (Far Right)
    canvas.save();
    canvas.translate(w * 0.74, h * 0.49);
    canvas.rotate(0.35);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: w * 0.12, height: h * 0.17),
      fillPaint,
    );
    canvas.restore();

    // 4. Botanical Habit Growth Sprout (Emerging between center toes)
    final stemPaint = Paint()
      ..color = const Color(0xFF6F9B73) // Calm Olive Sage
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.045
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;

    final stemPath = Path();
    stemPath.moveTo(w * 0.50, h * 0.43);
    stemPath.quadraticBezierTo(w * 0.48, h * 0.32, w * 0.50, h * 0.20);
    canvas.drawPath(stemPath, stemPaint);

    // Left Leaf (Botanical Olive Sage)
    final leftLeafPaint = Paint()
      ..color = const Color(0xFF4E6E52)
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final leftLeaf = Path()
      ..moveTo(w * 0.50, h * 0.27)
      ..cubicTo(w * 0.40, h * 0.26, w * 0.34, h * 0.20, w * 0.36, h * 0.15)
      ..cubicTo(w * 0.45, h * 0.16, w * 0.50, h * 0.22, w * 0.50, h * 0.27)
      ..close();
    canvas.drawPath(leftLeaf, leftLeafPaint);

    // Right Leaf (Warm Sunshine Honey Gold)
    final rightLeafPaint = Paint()
      ..color = const Color(0xFFDFA038)
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final rightLeaf = Path()
      ..moveTo(w * 0.50, h * 0.25)
      ..cubicTo(w * 0.59, h * 0.23, w * 0.65, h * 0.17, w * 0.63, h * 0.12)
      ..cubicTo(w * 0.54, h * 0.13, w * 0.50, h * 0.19, w * 0.50, h * 0.25)
      ..close();
    canvas.drawPath(rightLeaf, rightLeafPaint);

    // 5. RPG Habit Sparkle Star (Top Right Corner)
    final starPaint = Paint()
      ..color = const Color(0xFFFEF3C7)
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
