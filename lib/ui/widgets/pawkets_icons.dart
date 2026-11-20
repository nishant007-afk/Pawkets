import 'package:flutter/material.dart';

enum PawketsIconType {
  home,
  routines,
  shop,
  leaderboard,
  profile,
  dewdrop,
  shield,
  treats,
}

/// Custom-drawn rounded vector icons tailored to Pawkets' cute Botanical Sage aesthetic.
class PawketsIcon extends StatelessWidget {
  final PawketsIconType type;
  final double size;
  final Color color;
  final bool filled;

  const PawketsIcon({
    super.key,
    required this.type,
    this.size = 24,
    required this.color,
    this.filled = false,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _PawketsIconPainter(
          type: type,
          color: color,
          filled: filled,
        ),
      ),
    );
  }
}

class _PawketsIconPainter extends CustomPainter {
  final PawketsIconType type;
  final Color color;
  final bool filled;

  const _PawketsIconPainter({
    required this.type,
    required this.color,
    required this.filled,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.085
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()
      ..color = filled ? color : color.withValues(alpha: 0.14)
      ..style = PaintingStyle.fill;

    switch (type) {
      case PawketsIconType.home:
        final house = Path()
          ..moveTo(w * 0.16, h * 0.48)
          ..quadraticBezierTo(w * 0.50, h * 0.14, w * 0.50, h * 0.14)
          ..quadraticBezierTo(w * 0.50, h * 0.14, w * 0.84, h * 0.48)
          ..lineTo(w * 0.80, h * 0.48)
          ..lineTo(w * 0.80, h * 0.78)
          ..quadraticBezierTo(w * 0.80, h * 0.86, w * 0.72, h * 0.86)
          ..lineTo(w * 0.28, h * 0.86)
          ..quadraticBezierTo(w * 0.20, h * 0.86, w * 0.20, h * 0.78)
          ..lineTo(w * 0.20, h * 0.48)
          ..close();
        if (filled) canvas.drawPath(house, fill);
        canvas.drawPath(house, stroke);
        // Cute arched door
        final door = RRect.fromRectAndCorners(
          Rect.fromLTWH(w * 0.41, h * 0.58, w * 0.18, h * 0.28),
          topLeft: Radius.circular(w * 0.09),
          topRight: Radius.circular(w * 0.09),
        );
        canvas.drawRRect(
          door,
          filled
              ? (Paint()..color = Colors.white.withValues(alpha: 0.9))
              : stroke,
        );
        break;

      case PawketsIconType.routines:
        final card = RRect.fromRectAndRadius(
          Rect.fromLTWH(w * 0.16, h * 0.20, w * 0.68, h * 0.66),
          Radius.circular(w * 0.16),
        );
        if (filled) canvas.drawRRect(card, fill);
        canvas.drawRRect(card, stroke);
        // Top rings
        canvas.drawLine(Offset(w * 0.34, h * 0.13), Offset(w * 0.34, h * 0.24), stroke);
        canvas.drawLine(Offset(w * 0.66, h * 0.13), Offset(w * 0.66, h * 0.24), stroke);
        // Cute check inside
        final checkStroke = Paint()
          ..color = filled ? Colors.white : color
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.09
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round;
        canvas.drawPath(
          Path()
            ..moveTo(w * 0.34, h * 0.54)
            ..lineTo(w * 0.46, h * 0.66)
            ..lineTo(w * 0.67, h * 0.43),
          checkStroke,
        );
        break;

      case PawketsIconType.shop:
        // Cute boutique awning + bag body
        final bag = RRect.fromRectAndRadius(
          Rect.fromLTWH(w * 0.18, h * 0.36, w * 0.64, h * 0.50),
          Radius.circular(w * 0.14),
        );
        if (filled) canvas.drawRRect(bag, fill);
        canvas.drawRRect(bag, stroke);
        final handle = Path()
          ..moveTo(w * 0.36, h * 0.36)
          ..cubicTo(w * 0.36, h * 0.16, w * 0.64, h * 0.16, w * 0.64, h * 0.36);
        canvas.drawPath(handle, stroke);
        // Little smile / sparkle on bag
        canvas.drawCircle(
          Offset(w * 0.50, h * 0.61),
          w * 0.07,
          Paint()..color = filled ? Colors.white.withValues(alpha: 0.9) : color,
        );
        break;

      case PawketsIconType.leaderboard:
        // Cute rounded 3-step podium with tiny crown dot
        final left = RRect.fromRectAndRadius(
          Rect.fromLTWH(w * 0.13, h * 0.52, w * 0.22, h * 0.32),
          Radius.circular(w * 0.06),
        );
        final mid = RRect.fromRectAndRadius(
          Rect.fromLTWH(w * 0.39, h * 0.32, w * 0.22, h * 0.52),
          Radius.circular(w * 0.06),
        );
        final right = RRect.fromRectAndRadius(
          Rect.fromLTWH(w * 0.65, h * 0.60, w * 0.22, h * 0.24),
          Radius.circular(w * 0.06),
        );
        if (filled) {
          canvas.drawRRect(left, fill);
          canvas.drawRRect(mid, fill);
          canvas.drawRRect(right, fill);
        }
        canvas.drawRRect(left, stroke);
        canvas.drawRRect(mid, stroke);
        canvas.drawRRect(right, stroke);
        canvas.drawCircle(
          Offset(w * 0.50, h * 0.17),
          w * 0.065,
          Paint()..color = color,
        );
        break;

      case PawketsIconType.profile:
        // Cute Pip-inspired rounded penguin/character badge
        final head = Rect.fromCircle(
          center: Offset(w * 0.50, h * 0.35),
          radius: w * 0.16,
        );
        final body = Path()
          ..moveTo(w * 0.22, h * 0.84)
          ..cubicTo(w * 0.22, h * 0.60, w * 0.78, h * 0.60, w * 0.78, h * 0.84)
          ..close();
        if (filled) {
          canvas.drawOval(head, fill);
          canvas.drawPath(body, fill);
        }
        canvas.drawOval(head, stroke);
        canvas.drawPath(body, stroke);
        break;

      case PawketsIconType.dewdrop:
        final drop = Path()
          ..moveTo(w * 0.50, h * 0.14)
          ..cubicTo(w * 0.76, h * 0.44, w * 0.78, h * 0.84, w * 0.50, h * 0.86)
          ..cubicTo(w * 0.22, h * 0.84, w * 0.24, h * 0.44, w * 0.50, h * 0.14)
          ..close();
        if (filled) canvas.drawPath(drop, fill);
        canvas.drawPath(drop, stroke);
        break;

      case PawketsIconType.shield:
        final shield = Path()
          ..moveTo(w * 0.50, h * 0.14)
          ..lineTo(w * 0.80, h * 0.26)
          ..cubicTo(w * 0.80, h * 0.58, w * 0.68, h * 0.76, w * 0.50, h * 0.86)
          ..cubicTo(w * 0.32, h * 0.76, w * 0.20, h * 0.58, w * 0.20, h * 0.26)
          ..close();
        if (filled) canvas.drawPath(shield, fill);
        canvas.drawPath(shield, stroke);
        break;

      case PawketsIconType.treats:
        final bowl = Path()
          ..moveTo(w * 0.20, h * 0.52)
          ..lineTo(w * 0.80, h * 0.52)
          ..cubicTo(w * 0.78, h * 0.82, w * 0.22, h * 0.82, w * 0.20, h * 0.52)
          ..close();
        if (filled) canvas.drawPath(bowl, fill);
        canvas.drawPath(bowl, stroke);
        canvas.drawCircle(Offset(w * 0.40, h * 0.36), w * 0.08, stroke);
        canvas.drawCircle(Offset(w * 0.60, h * 0.36), w * 0.08, stroke);
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _PawketsIconPainter oldDelegate) =>
      oldDelegate.type != type ||
      oldDelegate.color != color ||
      oldDelegate.filled != filled;
}
