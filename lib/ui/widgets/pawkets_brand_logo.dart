import 'package:flutter/material.dart';

/// The official brand insignia for Pawkets.
/// Displays an iconic, modern pocket pet companion emblem:
/// a fresh emerald squircle badge featuring an adorable pocket companion
/// with cheerful smiling eyes, warm peach blush, a golden-tipped habit growth sprout,
/// cute resting paws, and a sparkling habit star.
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
    final topColor = primaryColor ?? const Color(0xFF2D6A4F);
    final botColor = secondaryColor ?? const Color(0xFF1B4332);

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
                  color: const Color(0xFF1B4332).withValues(alpha: 0.25),
                  blurRadius: size * 0.28,
                  offset: Offset(0, size * 0.10),
                ),
              ]
            : null,
      ),
      child: Center(
        child: CustomPaint(
          size: Size(size, size),
          painter: _PawketsCompanionBadgePainter(petColor: iconColor),
        ),
      ),
    );
  }
}

class _PawketsCompanionBadgePainter extends CustomPainter {
  final Color petColor;

  const _PawketsCompanionBadgePainter({required this.petColor});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. Soft radial ambient highlight in top-center
    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          Colors.white.withValues(alpha: 0.22),
          Colors.white.withValues(alpha: 0.0),
        ],
      ).createShader(
        Rect.fromCircle(
          center: Offset(w * 0.50, h * 0.45),
          radius: w * 0.45,
        ),
      );
    canvas.drawCircle(Offset(w * 0.50, h * 0.45), w * 0.45, glowPaint);

    // 2. Ears
    final earPaint = Paint()
      ..color = petColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    // Left Ear
    final leftEar = Path()
      ..moveTo(w * 0.27, h * 0.47)
      ..cubicTo(w * 0.20, h * 0.36, w * 0.18, h * 0.23, w * 0.23, h * 0.21)
      ..cubicTo(w * 0.30, h * 0.21, w * 0.38, h * 0.31, w * 0.40, h * 0.40)
      ..close();
    canvas.drawPath(leftEar, earPaint);

    // Right Ear
    final rightEar = Path()
      ..moveTo(w * 0.73, h * 0.47)
      ..cubicTo(w * 0.80, h * 0.36, w * 0.82, h * 0.23, w * 0.77, h * 0.21)
      ..cubicTo(w * 0.70, h * 0.21, w * 0.62, h * 0.31, w * 0.60, h * 0.40)
      ..close();
    canvas.drawPath(rightEar, earPaint);

    // Inner Ears (Soft Warm Peach Blush)
    final innerEarPaint = Paint()
      ..color = const Color(0xFFFDA4AF)
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final leftInner = Path()
      ..moveTo(w * 0.28, h * 0.43)
      ..cubicTo(w * 0.24, h * 0.35, w * 0.22, h * 0.27, w * 0.25, h * 0.25)
      ..cubicTo(w * 0.29, h * 0.25, w * 0.35, h * 0.33, w * 0.37, h * 0.39)
      ..close();
    canvas.drawPath(leftInner, innerEarPaint);

    final rightInner = Path()
      ..moveTo(w * 0.72, h * 0.43)
      ..cubicTo(w * 0.76, h * 0.35, w * 0.78, h * 0.27, w * 0.75, h * 0.25)
      ..cubicTo(w * 0.71, h * 0.25, w * 0.65, h * 0.33, w * 0.63, h * 0.39)
      ..close();
    canvas.drawPath(rightInner, innerEarPaint);

    // 3. Pet Head & Body Silhouette
    final headRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(w * 0.50, h * 0.58),
        width: w * 0.56,
        height: h * 0.45,
      ),
      Radius.circular(w * 0.24),
    );
    canvas.drawRRect(headRect, earPaint);

    // 4. Growth Sprout (Habit growth motif on companion head)
    final stemPaint = Paint()
      ..color = const Color(0xFF529E72)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.035
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;

    final stemPath = Path()
      ..moveTo(w * 0.50, h * 0.36)
      ..quadraticBezierTo(w * 0.49, h * 0.27, w * 0.50, h * 0.22);
    canvas.drawPath(stemPath, stemPaint);

    // Left Sprout Leaf (Botanical Sage)
    final leftLeafPaint = Paint()
      ..color = const Color(0xFF529E72)
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final leftLeaf = Path()
      ..moveTo(w * 0.50, h * 0.25)
      ..cubicTo(w * 0.43, h * 0.23, w * 0.38, h * 0.18, w * 0.39, h * 0.14)
      ..cubicTo(w * 0.46, h * 0.15, w * 0.50, h * 0.21, w * 0.50, h * 0.25)
      ..close();
    canvas.drawPath(leftLeaf, leftLeafPaint);

    // Right Sprout Leaf (Golden Sunshine)
    final rightLeafPaint = Paint()
      ..color = const Color(0xFFFBBF24)
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final rightLeaf = Path()
      ..moveTo(w * 0.50, h * 0.25)
      ..cubicTo(w * 0.57, h * 0.23, w * 0.62, h * 0.18, w * 0.61, h * 0.14)
      ..cubicTo(w * 0.54, h * 0.15, w * 0.50, h * 0.21, w * 0.50, h * 0.25)
      ..close();
    canvas.drawPath(rightLeaf, rightLeafPaint);

    // 5. Face Details (Warm, happy expressions)
    final inkColor = const Color(0xFF0F172A);
    final eyePaint = Paint()
      ..color = inkColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.035
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;

    // Left Smiling Eye ^
    final leftEye = Path()
      ..moveTo(w * 0.37, h * 0.56)
      ..quadraticBezierTo(w * 0.42, h * 0.51, w * 0.46, h * 0.56);
    canvas.drawPath(leftEye, eyePaint);

    // Right Smiling Eye ^
    final rightEye = Path()
      ..moveTo(w * 0.54, h * 0.56)
      ..quadraticBezierTo(w * 0.58, h * 0.51, w * 0.63, h * 0.56);
    canvas.drawPath(rightEye, eyePaint);

    // Cute Button Nose
    final nosePaint = Paint()
      ..color = inkColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    final nosePath = Path()
      ..moveTo(w * 0.48, h * 0.60)
      ..lineTo(w * 0.52, h * 0.60)
      ..lineTo(w * 0.50, h * 0.625)
      ..close();
    canvas.drawPath(nosePath, nosePaint);

    // Soft Smile
    final mouthPaint = Paint()
      ..color = inkColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.026
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;

    final mouth = Path()
      ..moveTo(w * 0.45, h * 0.64)
      ..quadraticBezierTo(w * 0.48, h * 0.665, w * 0.50, h * 0.64)
      ..quadraticBezierTo(w * 0.52, h * 0.665, w * 0.55, h * 0.64);
    canvas.drawPath(mouth, mouthPaint);

    // Cheerful Rosy Blush Cheeks
    final cheekPaint = Paint()
      ..color = const Color(0xFFFB7185).withValues(alpha: 0.85)
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    canvas.drawCircle(Offset(w * 0.33, h * 0.62), w * 0.048, cheekPaint);
    canvas.drawCircle(Offset(w * 0.67, h * 0.62), w * 0.048, cheekPaint);

    // 6. Cute Companion Paws (resting on bottom)
    final pawPaint = Paint()
      ..color = petColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final pawShadow = Paint()
      ..color = const Color(0xFF047857).withValues(alpha: 0.20)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.016
      ..isAntiAlias = true;

    final leftPaw = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(w * 0.39, h * 0.77),
        width: w * 0.13,
        height: h * 0.09,
      ),
      Radius.circular(w * 0.05),
    );
    canvas.drawRRect(leftPaw, pawPaint);
    canvas.drawRRect(leftPaw, pawShadow);

    final rightPaw = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(w * 0.61, h * 0.77),
        width: w * 0.13,
        height: h * 0.09,
      ),
      Radius.circular(w * 0.05),
    );
    canvas.drawRRect(rightPaw, pawPaint);
    canvas.drawRRect(rightPaw, pawShadow);

    // 7. RPG Habit Sparkle Star (Top Right)
    final starPaint = Paint()
      ..color = const Color(0xFFFDE68A)
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final starPath = Path();
    final sx = w * 0.81;
    final sy = h * 0.18;
    final sr = w * 0.06;
    starPath.moveTo(sx, sy - sr);
    starPath.quadraticBezierTo(sx, sy, sx + sr, sy);
    starPath.quadraticBezierTo(sx, sy, sx, sy + sr);
    starPath.quadraticBezierTo(sx, sy, sx - sr, sy);
    starPath.quadraticBezierTo(sx, sy, sx, sy - sr);
    starPath.close();
    canvas.drawPath(starPath, starPaint);
  }

  @override
  bool shouldRepaint(covariant _PawketsCompanionBadgePainter oldDelegate) =>
      oldDelegate.petColor != petColor;
}
