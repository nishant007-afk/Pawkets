import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Pawkets brand mark: a friendly paw with a sprout accent in a soft squircle.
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
    this.pawColor = const Color(0xFFFFF8F1),
    this.leafColor = const Color(0xFF58B37C),
    this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final r = borderRadius ?? (size * 0.26);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(r),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _lighten(backgroundColor, 0.06),
            backgroundColor,
            _darken(backgroundColor, 0.08),
          ],
        ),
        boxShadow: showShadow
            ? [
                BoxShadow(
                  color: backgroundColor.withValues(alpha: 0.35),
                  blurRadius: size * 0.2,
                  offset: Offset(0, size * 0.06),
                ),
              ]
            : null,
      ),
      child: Stack(
        children: [
          // soft highlight
          Positioned(
            left: size * 0.12,
            top: size * 0.1,
            child: Container(
              width: size * 0.34,
              height: size * 0.18,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(size),
                color: Colors.white.withValues(alpha: 0.08),
              ),
            ),
          ),
          Center(
            child: CustomPaint(
              size: Size(size * 0.64, size * 0.64),
              painter: _PawketsMarkPainter(
                pawColor: pawColor,
                leafColor: leafColor ?? const Color(0xFF58B37C),
                padAccent: accentColor ?? const Color(0xFFFFD9C7),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static Color _lighten(Color c, double amount) {
    final hsl = HSLColor.fromColor(c);
    return hsl.withLightness((hsl.lightness + amount).clamp(0.0, 1.0)).toColor();
  }

  static Color _darken(Color c, double amount) {
    final hsl = HSLColor.fromColor(c);
    return hsl.withLightness((hsl.lightness - amount).clamp(0.0, 1.0)).toColor();
  }
}

class _PawketsMarkPainter extends CustomPainter {
  final Color pawColor;
  final Color leafColor;
  final Color padAccent;

  const _PawketsMarkPainter({
    required this.pawColor,
    required this.leafColor,
    required this.padAccent,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final paint = Paint()..color = pawColor..style = PaintingStyle.fill..isAntiAlias = true;

    // cute main pad (rounded heart-ish blob)
    final padCenter = Offset(w * 0.5, h * 0.68);
    final pad = Path()
      ..moveTo(w * 0.5, h * 0.82)
      ..cubicTo(w * 0.32, h * 0.78, w * 0.24, h * 0.66, w * 0.28, h * 0.56)
      ..cubicTo(w * 0.32, h * 0.48, w * 0.42, h * 0.5, w * 0.5, h * 0.55)
      ..cubicTo(w * 0.58, h * 0.5, w * 0.68, h * 0.48, w * 0.72, h * 0.56)
      ..cubicTo(w * 0.76, h * 0.66, w * 0.68, h * 0.78, w * 0.5, h * 0.82)
      ..close();
    canvas.drawPath(pad, paint);
    // inner pad highlight
    canvas.drawOval(Rect.fromCenter(center: padCenter.translate(-w*0.04, -h*0.03), width: w*0.16, height: h*0.1), Paint()..color = Colors.white.withValues(alpha: 0.18));

    // toes (round, friendly spacing)
    void toe(Offset c, double rw, double rh, double rot) {
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(rot);
      canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: rw, height: rh), paint);
      canvas.restore();
    }
    toe(Offset(w * 0.22, h * 0.42), w * 0.19, h * 0.24, -0.25);
    toe(Offset(w * 0.39, h * 0.26), w * 0.18, h * 0.25, -0.08);
    toe(Offset(w * 0.61, h * 0.26), w * 0.18, h * 0.25, 0.08);
    toe(Offset(w * 0.78, h * 0.42), w * 0.19, h * 0.24, 0.25);

    // sprout leaf accent
    final leaf = Path()
      ..moveTo(w * 0.74, h * 0.08)
      ..cubicTo(w * 0.9, h * 0.14, w * 0.9, h * 0.32, w * 0.76, h * 0.38)
      ..cubicTo(w * 0.68, h * 0.3, w * 0.67, h * 0.17, w * 0.74, h * 0.08)
      ..close();
    canvas.drawPath(leaf, Paint()..color = leafColor..style = PaintingStyle.fill);
    // stem/vein
    final stem = Paint()
      ..color = const Color(0xFF3D8E63)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = w * 0.028;
    final stemPath = Path()
      ..moveTo(w * 0.75, h * 0.11)
      ..quadraticBezierTo(w * 0.76, h * 0.23, w * 0.77, h * 0.34);
    canvas.drawPath(stemPath, stem);
    // tiny sparkle dot for charm
    canvas.drawCircle(Offset(w * 0.17, h * 0.22), w * 0.018, Paint()..color = Colors.white.withValues(alpha: 0.35));
  }

  @override
  bool shouldRepaint(covariant _PawketsMarkPainter oldDelegate) =>
      oldDelegate.pawColor != pawColor || oldDelegate.leafColor != leafColor || oldDelegate.padAccent != padAccent;
}
