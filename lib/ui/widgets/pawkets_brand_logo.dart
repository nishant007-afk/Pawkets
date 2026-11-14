import 'package:flutter/material.dart';

/// The official, consistent visual branding badge for Pawkets.
/// Displays a squircle badge with a paw print and optional sage leaf accent.
class PawketsBrandLogo extends StatelessWidget {
  final double size;
  final double? borderRadius;
  final bool showShadow;
  final Color backgroundColor;
  final Color pawColor;
  final Color? leafColor;

  const PawketsBrandLogo({
    super.key,
    this.size = 88.0,
    this.borderRadius,
    this.showShadow = true,
    this.backgroundColor = const Color(0xFF163022),
    this.pawColor = const Color(0xFFF4F1EA),
    this.leafColor,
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
          painter: _PawketsPawPainter(pawColor, leafColor: leafColor),
        ),
      ),
    );
  }
}

class _PawketsPawPainter extends CustomPainter {
  final Color color;
  final Color? leafColor;

  const _PawketsPawPainter(this.color, {this.leafColor});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final w = size.width;
    final h = size.height;

    // Center bottom main pad
    final padRect = Rect.fromCenter(
      center: Offset(w * 0.50, h * 0.70),
      width: w * 0.56,
      height: h * 0.46,
    );
    canvas.drawOval(padRect, paint);

    // 4 toes
    canvas.drawOval(Rect.fromCenter(center: Offset(w * 0.18, h * 0.42), width: w * 0.22, height: h * 0.30), paint);
    canvas.drawOval(Rect.fromCenter(center: Offset(w * 0.38, h * 0.24), width: w * 0.20, height: h * 0.32), paint);
    canvas.drawOval(Rect.fromCenter(center: Offset(w * 0.62, h * 0.24), width: w * 0.20, height: h * 0.32), paint);
    canvas.drawOval(Rect.fromCenter(center: Offset(w * 0.82, h * 0.42), width: w * 0.22, height: h * 0.30), paint);

    if (leafColor != null) {
      final leafPaint = Paint()..color = leafColor!..style = PaintingStyle.fill..isAntiAlias = true;
      final leaf = Path()
        ..moveTo(w * 0.72, h * 0.06)
        ..quadraticBezierTo(w * 0.92, h * 0.14, w * 0.84, h * 0.36)
        ..quadraticBezierTo(w * 0.70, h * 0.28, w * 0.72, h * 0.06)
        ..close();
      canvas.drawPath(leaf, leafPaint);
      final vein = Paint()
        ..color = const Color(0xFF3E8E63)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.03
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(w * 0.76, h * 0.12), Offset(w * 0.81, h * 0.30), vein);
    }
  }

  @override
  bool shouldRepaint(covariant _PawketsPawPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.leafColor != leafColor;
}
