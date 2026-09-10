import 'package:flutter/material.dart';

/// The official, consistent visual branding badge for Pawkets.
/// Displays the exact brand crest (Indigo rounded container with crisp paw print)
/// matching the Android launcher icon, splash window, and in-app brand headers.
class PawketsBrandLogo extends StatelessWidget {
  final double size;
  final double? borderRadius;
  final bool showShadow;
  final Color backgroundColor;
  final Color pawColor;

  const PawketsBrandLogo({
    super.key,
    this.size = 88.0,
    this.borderRadius,
    this.showShadow = true,
    this.backgroundColor = const Color(0xFF4F46E5),
    this.pawColor = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveRadius = borderRadius ?? (size * 0.22);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(effectiveRadius),
        boxShadow: showShadow
            ? [
                BoxShadow(
                  color: backgroundColor.withValues(alpha: 0.35),
                  blurRadius: size * 0.18,
                  offset: Offset(0, size * 0.05),
                ),
              ]
            : null,
      ),
      child: Center(
        child: CustomPaint(
          size: Size(size * 0.62, size * 0.62),
          painter: _PawketsPawPainter(pawColor),
        ),
      ),
    );
  }
}

class _PawketsPawPainter extends CustomPainter {
  final Color color;

  const _PawketsPawPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final w = size.width;
    final h = size.height;

    // Center bottom main pad: oval with center at (w * 0.50, h * 0.68)
    final padRect = Rect.fromCenter(
      center: Offset(w * 0.50, h * 0.68),
      width: w * 0.58,
      height: h * 0.48,
    );
    canvas.drawOval(padRect, paint);

    // 4 Distinct Toes matching vector specification
    // Outer Left Toe
    final t1 = Rect.fromCenter(
      center: Offset(w * 0.16, h * 0.38),
      width: w * 0.22,
      height: h * 0.32,
    );
    canvas.drawOval(t1, paint);

    // Inner Left Toe
    final t2 = Rect.fromCenter(
      center: Offset(w * 0.38, h * 0.19),
      width: w * 0.20,
      height: h * 0.34,
    );
    canvas.drawOval(t2, paint);

    // Inner Right Toe
    final t3 = Rect.fromCenter(
      center: Offset(w * 0.62, h * 0.19),
      width: w * 0.20,
      height: h * 0.34,
    );
    canvas.drawOval(t3, paint);

    // Outer Right Toe
    final t4 = Rect.fromCenter(
      center: Offset(w * 0.84, h * 0.38),
      width: w * 0.22,
      height: h * 0.32,
    );
    canvas.drawOval(t4, paint);
  }

  @override
  bool shouldRepaint(covariant _PawketsPawPainter oldDelegate) =>
      oldDelegate.color != color;
}
