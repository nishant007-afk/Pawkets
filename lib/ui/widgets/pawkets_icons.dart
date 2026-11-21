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
  xp,
  edit,
  add,
  search,
  archive,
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
      ..strokeWidth = w * 0.088
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final cutout = Paint()
      ..color = Colors.white.withValues(alpha: 0.92)
      ..style = PaintingStyle.fill;
    final cutoutStroke = Paint()
      ..color = Colors.white.withValues(alpha: 0.92)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.085
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    switch (type) {
      case PawketsIconType.home:
        final house = Path()
          ..moveTo(w * 0.14, h * 0.48)
          ..lineTo(w * 0.50, h * 0.16)
          ..lineTo(w * 0.86, h * 0.48)
          ..lineTo(w * 0.78, h * 0.48)
          ..lineTo(w * 0.78, h * 0.80)
          ..quadraticBezierTo(w * 0.78, h * 0.86, w * 0.70, h * 0.86)
          ..lineTo(w * 0.30, h * 0.86)
          ..quadraticBezierTo(w * 0.22, h * 0.86, w * 0.22, h * 0.80)
          ..lineTo(w * 0.22, h * 0.48)
          ..close();

        if (filled) {
          canvas.drawPath(house, fill);
          canvas.drawPath(house, stroke);
          // Crisp arched door cutout
          final door = RRect.fromRectAndCorners(
            Rect.fromLTWH(w * 0.41, h * 0.56, w * 0.18, h * 0.30),
            topLeft: Radius.circular(w * 0.09),
            topRight: Radius.circular(w * 0.09),
          );
          canvas.drawRRect(door, cutout);
        } else {
          canvas.drawPath(house, stroke);
          final door = RRect.fromRectAndCorners(
            Rect.fromLTWH(w * 0.42, h * 0.60, w * 0.16, h * 0.26),
            topLeft: Radius.circular(w * 0.08),
            topRight: Radius.circular(w * 0.08),
          );
          canvas.drawRRect(door, stroke);
        }
        break;

      case PawketsIconType.routines:
        final card = RRect.fromRectAndRadius(
          Rect.fromLTWH(w * 0.16, h * 0.22, w * 0.68, h * 0.64),
          Radius.circular(w * 0.16),
        );
        if (filled) canvas.drawRRect(card, fill);
        canvas.drawRRect(card, stroke);
        canvas.drawLine(Offset(w * 0.34, h * 0.13), Offset(w * 0.34, h * 0.24), stroke);
        canvas.drawLine(Offset(w * 0.66, h * 0.13), Offset(w * 0.66, h * 0.24), stroke);
        canvas.drawPath(
          Path()
            ..moveTo(w * 0.34, h * 0.55)
            ..lineTo(w * 0.46, h * 0.67)
            ..lineTo(w * 0.67, h * 0.44),
          filled ? cutoutStroke : stroke,
        );
        break;

      case PawketsIconType.shop:
        final bag = RRect.fromRectAndRadius(
          Rect.fromLTWH(w * 0.18, h * 0.36, w * 0.64, h * 0.50),
          Radius.circular(w * 0.14),
        );
        if (filled) canvas.drawRRect(bag, fill);
        canvas.drawRRect(bag, stroke);
        canvas.drawPath(
          Path()
            ..moveTo(w * 0.36, h * 0.36)
            ..cubicTo(w * 0.36, h * 0.16, w * 0.64, h * 0.16, w * 0.64, h * 0.36),
          stroke,
        );
        canvas.drawCircle(
          Offset(w * 0.50, h * 0.61),
          w * 0.075,
          filled ? cutout : fill,
        );
        break;

      case PawketsIconType.leaderboard:
        final left = RRect.fromRectAndRadius(
          Rect.fromLTWH(w * 0.11, h * 0.50, w * 0.22, h * 0.36),
          Radius.circular(w * 0.055),
        );
        final mid = RRect.fromRectAndRadius(
          Rect.fromLTWH(w * 0.39, h * 0.32, w * 0.22, h * 0.54),
          Radius.circular(w * 0.055),
        );
        final right = RRect.fromRectAndRadius(
          Rect.fromLTWH(w * 0.67, h * 0.58, w * 0.22, h * 0.28),
          Radius.circular(w * 0.055),
        );
        if (filled) {
          canvas.drawRRect(left, fill);
          canvas.drawRRect(mid, fill);
          canvas.drawRRect(right, fill);
          canvas.drawCircle(Offset(w * 0.50, h * 0.17), w * 0.085, fill);
        } else {
          canvas.drawRRect(left, stroke);
          canvas.drawRRect(mid, stroke);
          canvas.drawRRect(right, stroke);
          canvas.drawCircle(Offset(w * 0.50, h * 0.17), w * 0.065, fill);
        }
        break;

      case PawketsIconType.profile:
        final headCenter = Offset(w * 0.50, h * 0.34);
        final body = Path()
          ..moveTo(w * 0.22, h * 0.85)
          ..cubicTo(w * 0.22, h * 0.58, w * 0.78, h * 0.58, w * 0.78, h * 0.85)
          ..close();
        if (filled) {
          canvas.drawCircle(headCenter, w * 0.16, fill);
          canvas.drawPath(body, fill);
        }
        canvas.drawCircle(headCenter, w * 0.16, stroke);
        canvas.drawPath(body, stroke);
        break;

      case PawketsIconType.dewdrop:
        final drop = Path()
          ..moveTo(w * 0.50, h * 0.13)
          ..cubicTo(w * 0.77, h * 0.44, w * 0.79, h * 0.84, w * 0.50, h * 0.87)
          ..cubicTo(w * 0.21, h * 0.84, w * 0.23, h * 0.44, w * 0.50, h * 0.13)
          ..close();
        if (filled) {
          canvas.drawPath(drop, fill);
          canvas.drawArc(
            Rect.fromCenter(center: Offset(w * 0.44, h * 0.62), width: w * 0.22, height: h * 0.26),
            2.1,
            1.2,
            false,
            cutoutStroke,
          );
        } else {
          canvas.drawPath(drop, stroke);
        }
        break;

      case PawketsIconType.shield:
        final shield = Path()
          ..moveTo(w * 0.50, h * 0.13)
          ..lineTo(w * 0.81, h * 0.26)
          ..cubicTo(w * 0.81, h * 0.58, w * 0.68, h * 0.77, w * 0.50, h * 0.87)
          ..cubicTo(w * 0.32, h * 0.77, w * 0.19, h * 0.58, w * 0.19, h * 0.26)
          ..close();
        if (filled) {
          canvas.drawPath(shield, fill);
          canvas.drawPath(
            Path()
              ..moveTo(w * 0.37, h * 0.50)
              ..lineTo(w * 0.47, h * 0.60)
              ..lineTo(w * 0.64, h * 0.42),
            cutoutStroke,
          );
        } else {
          canvas.drawPath(shield, stroke);
        }
        break;

      case PawketsIconType.treats:
        final bowl = Path()
          ..moveTo(w * 0.18, h * 0.52)
          ..lineTo(w * 0.82, h * 0.52)
          ..cubicTo(w * 0.78, h * 0.84, w * 0.22, h * 0.84, w * 0.18, h * 0.52)
          ..close();
        if (filled) canvas.drawPath(bowl, fill);
        canvas.drawPath(bowl, stroke);
        canvas.drawCircle(Offset(w * 0.40, h * 0.35), w * 0.08, filled ? fill : stroke);
        canvas.drawCircle(Offset(w * 0.60, h * 0.35), w * 0.08, filled ? fill : stroke);
        break;

      case PawketsIconType.xp:
        final bolt = Path()
          ..moveTo(w * 0.56, h * 0.14)
          ..lineTo(w * 0.26, h * 0.54)
          ..lineTo(w * 0.48, h * 0.54)
          ..lineTo(w * 0.42, h * 0.86)
          ..lineTo(w * 0.74, h * 0.46)
          ..lineTo(w * 0.52, h * 0.46)
          ..close();
        if (filled) canvas.drawPath(bolt, fill);
        canvas.drawPath(bolt, stroke);
        break;

      case PawketsIconType.edit:
        // Soft rounded pencil
        final pencil = Path()
          ..moveTo(w * 0.22, h * 0.78)
          ..lineTo(w * 0.26, h * 0.58)
          ..lineTo(w * 0.66, h * 0.18)
          ..quadraticBezierTo(w * 0.74, h * 0.12, w * 0.82, h * 0.20)
          ..quadraticBezierTo(w * 0.88, h * 0.28, w * 0.82, h * 0.34)
          ..lineTo(w * 0.42, h * 0.74)
          ..close();
        canvas.drawPath(pencil, stroke);
        canvas.drawLine(Offset(w * 0.58, h * 0.26), Offset(w * 0.74, h * 0.42), stroke);
        break;

      case PawketsIconType.add:
        canvas.drawCircle(Offset(w * 0.50, h * 0.50), w * 0.36, stroke);
        canvas.drawLine(Offset(w * 0.50, h * 0.34), Offset(w * 0.50, h * 0.66), stroke);
        canvas.drawLine(Offset(w * 0.34, h * 0.50), Offset(w * 0.66, h * 0.50), stroke);
        break;

      case PawketsIconType.search:
        canvas.drawCircle(Offset(w * 0.45, h * 0.45), w * 0.26, stroke);
        canvas.drawLine(Offset(w * 0.64, h * 0.64), Offset(w * 0.82, h * 0.82), stroke);
        break;

      case PawketsIconType.archive:
        final box = RRect.fromRectAndRadius(
          Rect.fromLTWH(w * 0.18, h * 0.34, w * 0.64, h * 0.50),
          Radius.circular(w * 0.12),
        );
        final lid = RRect.fromRectAndRadius(
          Rect.fromLTWH(w * 0.13, h * 0.20, w * 0.74, h * 0.16),
          Radius.circular(w * 0.08),
        );
        canvas.drawRRect(box, stroke);
        canvas.drawRRect(lid, stroke);
        canvas.drawLine(Offset(w * 0.40, h * 0.54), Offset(w * 0.60, h * 0.54), stroke);
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _PawketsIconPainter oldDelegate) =>
      oldDelegate.type != type ||
      oldDelegate.color != color ||
      oldDelegate.filled != filled;
}
