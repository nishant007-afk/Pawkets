import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../../core/theme/game_theme.dart';

enum MascotMood { calm, waving, curious, happy, cheering }

/// Pip — the Botanical Sage Penguin mascot of Pawkets.
/// Rounded sage-pine penguin silhouette, heart-shaped warm cream face & belly,
/// expressive blinking eyes, cute amber beak, waving flipper, and a tiny head sprout.
class PawketsMascot extends StatefulWidget {
  final double size;
  final MascotMood mood;
  final bool animate;

  const PawketsMascot({
    super.key,
    this.size = 76,
    this.mood = MascotMood.calm,
    this.animate = true,
  });

  @override
  State<PawketsMascot> createState() => _PawketsMascotState();
}

class _PawketsMascotState extends State<PawketsMascot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3400),
    );
    if (widget.animate) {
      _ctrl.repeat();
    }
  }

  @override
  void didUpdateWidget(PawketsMascot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animate && !_ctrl.isAnimating) {
      _ctrl.repeat();
    } else if (!widget.animate && _ctrl.isAnimating) {
      _ctrl.stop();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) {
        final t = widget.animate ? _ctrl.value : 0.0;
        final phase = t * math.pi * 2;
        final bob = math.sin(phase) * (widget.size * 0.032);
        final breath = math.sin(phase - 0.6);
        final tilt = math.sin(phase + 0.4) *
            (widget.mood == MascotMood.curious || widget.mood == MascotMood.cheering
                ? 0.065
                : 0.042);
        final isBlinking = (t > 0.76 && t < 0.81) || (t > 0.86 && t < 0.90);
        final leafSway = math.sin(phase + 0.7) * 0.11;
        final idleSway = math.sin(phase + 0.3) * 0.09;
        final waveAngle = widget.mood == MascotMood.waving ||
                widget.mood == MascotMood.cheering
            ? math.sin(t * math.pi * 6) * 0.28
            : 0.0;

        return Transform.translate(
          offset: Offset(0, bob),
          child: Transform.rotate(
            angle: tilt,
            child: Transform.scale(
              scaleX: 1.0 + breath * 0.018,
              scaleY: 1.0 - breath * 0.018,
              child: SizedBox(
                width: widget.size,
                height: widget.size,
                child: CustomPaint(
                  painter: _PenguinMascotPainter(
                    mood: widget.mood,
                    isBlinking: isBlinking,
                    leafSway: leafSway,
                    idleSway: idleSway,
                    waveAngle: waveAngle,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Mascot paired with a clean speech bubble for onboarding and empty states.
class MascotGuideBanner extends StatelessWidget {
  final String message;
  final MascotMood mood;
  final double mascotSize;

  const MascotGuideBanner({
    super.key,
    required this.message,
    this.mood = MascotMood.calm,
    this.mascotSize = 62,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = GameTheme.surfaceOf(isDark);
    final border = GameTheme.borderOf(isDark);
    final tp = GameTheme.textPrimaryOf(isDark);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        TweenAnimationBuilder<double>(
          key: ValueKey(message),
          tween: Tween<double>(begin: 0.92, end: 1.0),
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutBack,
          builder: (context, scale, child) => Transform.scale(
            scale: scale,
            child: child,
          ),
          child: PawketsMascot(size: mascotSize, mood: mood),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: border, width: 1.2),
              boxShadow: [
                BoxShadow(
                  color: GameTheme.borderBottomOf(isDark).withValues(alpha: 0.4),
                  offset: const Offset(0, 2),
                  blurRadius: 0,
                ),
              ],
            ),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              switchInCurve: Curves.easeOutCubic,
              child: Text(
                message,
                key: ValueKey(message),
                style: TextStyle(
                  fontFamily: GameTextStyles.bodyFamily,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  height: 1.38,
                  color: tp,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _PenguinMascotPainter extends CustomPainter {
  final MascotMood mood;
  final bool isBlinking;
  final double leafSway;
  final double idleSway;
  final double waveAngle;

  const _PenguinMascotPainter({
    required this.mood,
    required this.isBlinking,
    required this.leafSway,
    required this.idleSway,
    required this.waveAngle,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w * 0.50;

    final sageTop = const Color(0xFF5D926C);
    final sageMid = const Color(0xFF457554);
    final sageDeep = const Color(0xFF2F543A);
    final cream = const Color(0xFFF7F8F3);
    final amber = const Color(0xFFE59D3C);
    final amberDark = const Color(0xFFC87D22);

    // 1. Signature tiny two-leaf botanical sprout on penguin crown
    canvas.save();
    canvas.translate(cx, h * 0.22);
    canvas.rotate(leafSway);
    canvas.drawPath(
      Path()
        ..moveTo(0, 0)
        ..quadraticBezierTo(-w * 0.01, -h * 0.07, 0, -h * 0.13),
      Paint()
        ..color = sageDeep
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.036
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(
      Path()
        ..moveTo(0, -h * 0.09)
        ..cubicTo(-w * 0.11, -h * 0.10, -w * 0.14, -h * 0.16, -w * 0.09, -h * 0.19)
        ..cubicTo(-w * 0.03, -h * 0.19, 0, -h * 0.14, 0, -h * 0.09)
        ..close(),
      Paint()..color = const Color(0xFF83B891),
    );
    canvas.drawPath(
      Path()
        ..moveTo(0, -h * 0.11)
        ..cubicTo(w * 0.10, -h * 0.12, w * 0.13, -h * 0.18, w * 0.08, -h * 0.20)
        ..cubicTo(w * 0.03, -h * 0.20, 0, -h * 0.15, 0, -h * 0.11)
        ..close(),
      Paint()..color = const Color(0xFFE5BA5C),
    );
    canvas.restore();

    // 2. Cute webbed penguin feet (underneath body)
    final footPaint = Paint()..color = amberDark;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx - w * 0.13, h * 0.87),
        width: w * 0.15,
        height: h * 0.07,
      ),
      footPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx + w * 0.13, h * 0.87),
        width: w * 0.15,
        height: h * 0.07,
      ),
      footPaint,
    );

    // 3. Left & Right Penguin Flippers (clearly visible outside body)
    canvas.save();
    canvas.translate(cx - w * 0.31, h * 0.54);
    canvas.rotate(0.55 + idleSway);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(-w * 0.04, h * 0.06), width: w * 0.14, height: h * 0.26),
      Paint()..color = sageDeep,
    );
    canvas.restore();

    canvas.save();
    canvas.translate(cx + w * 0.31, h * 0.50);
    final isWaving = mood == MascotMood.waving || mood == MascotMood.cheering;
    canvas.rotate(isWaving ? (-2.25 + waveAngle) : (-0.55 - idleSway));
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.04, h * 0.05), width: w * 0.14, height: h * 0.26),
      Paint()..color = sageDeep,
    );
    canvas.restore();

    // 4. Rounded Pear/Egg Penguin Body
    final bodyPath = Path()
      ..moveTo(cx, h * 0.20)
      ..cubicTo(cx + w * 0.28, h * 0.20, cx + w * 0.34, h * 0.44, cx + w * 0.33, h * 0.64)
      ..cubicTo(cx + w * 0.32, h * 0.82, cx + w * 0.18, h * 0.87, cx, h * 0.87)
      ..cubicTo(cx - w * 0.18, h * 0.87, cx - w * 0.32, h * 0.82, cx - w * 0.33, h * 0.64)
      ..cubicTo(cx - w * 0.34, h * 0.44, cx - w * 0.28, h * 0.20, cx, h * 0.20)
      ..close();

    canvas.drawPath(
      bodyPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [sageTop, sageMid, sageDeep],
          stops: const [0.0, 0.58, 1.0],
        ).createShader(Rect.fromLTWH(0, h * 0.20, w, h * 0.68)),
    );

    // 5. Classic Penguin Heart-Shaped Face Mask + Rounded Cream Belly
    final bellyPath = Path()
      ..moveTo(cx, h * 0.36)
      // Right brow curve
      ..cubicTo(cx + w * 0.08, h * 0.28, cx + w * 0.23, h * 0.31, cx + w * 0.23, h * 0.46)
      ..cubicTo(cx + w * 0.23, h * 0.52, cx + w * 0.25, h * 0.58, cx + w * 0.24, h * 0.68)
      ..cubicTo(cx + w * 0.22, h * 0.80, cx + w * 0.12, h * 0.84, cx, h * 0.84)
      ..cubicTo(cx - w * 0.12, h * 0.84, cx - w * 0.22, h * 0.80, cx - w * 0.24, h * 0.68)
      ..cubicTo(cx - w * 0.25, h * 0.58, cx - w * 0.23, h * 0.52, cx - w * 0.23, h * 0.46)
      // Left brow curve
      ..cubicTo(cx - w * 0.23, h * 0.31, cx - w * 0.08, h * 0.28, cx, h * 0.36)
      ..close();
    canvas.drawPath(bellyPath, Paint()..color = cream);

    // 6. Rosy Apricot Cheeks
    final cheekPaint = Paint()
      ..color = const Color(0xFFE79C8D).withValues(alpha: 0.55);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx - w * 0.165, h * 0.51), width: w * 0.085, height: h * 0.05),
      cheekPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx + w * 0.165, h * 0.51), width: w * 0.085, height: h * 0.05),
      cheekPaint,
    );

    // 7. Expressive Penguin Eyes
    final ink = const Color(0xFF1E2420);
    if (isBlinking || mood == MascotMood.happy || mood == MascotMood.cheering) {
      final arcPaint = Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.032
        ..strokeCap = StrokeCap.round;

      if (isBlinking) {
        canvas.drawLine(Offset(cx - w * 0.16, h * 0.44), Offset(cx - w * 0.07, h * 0.44), arcPaint);
        canvas.drawLine(Offset(cx + w * 0.07, h * 0.44), Offset(cx + w * 0.16, h * 0.44), arcPaint);
      } else {
        canvas.drawPath(
          Path()
            ..moveTo(cx - w * 0.165, h * 0.45)
            ..quadraticBezierTo(cx - w * 0.115, h * 0.39, cx - w * 0.065, h * 0.45),
          arcPaint,
        );
        canvas.drawPath(
          Path()
            ..moveTo(cx + w * 0.065, h * 0.45)
            ..quadraticBezierTo(cx + w * 0.115, h * 0.39, cx + w * 0.165, h * 0.45),
          arcPaint,
        );
      }
    } else {
      void drawEye(double ex, double ey) {
        canvas.drawCircle(Offset(ex, ey), w * 0.062, Paint()..color = ink);
        canvas.drawCircle(
          Offset(ex - w * 0.020, ey - h * 0.020),
          w * 0.022,
          Paint()..color = Colors.white,
        );
        canvas.drawCircle(
          Offset(ex + w * 0.018, ey + h * 0.018),
          w * 0.010,
          Paint()..color = Colors.white.withValues(alpha: 0.78),
        );
      }

      final eyeY = mood == MascotMood.curious ? h * 0.43 : h * 0.44;
      drawEye(cx - w * 0.115, eyeY);
      drawEye(cx + w * 0.115, eyeY);
    }

    // 8. Cute Rounded Penguin Beak (open happy smile when waving/happy/cheering)
    final isSmiling = mood == MascotMood.waving ||
        mood == MascotMood.happy ||
        mood == MascotMood.cheering;
    final beakPath = Path()
      ..moveTo(cx - w * 0.072, h * 0.485)
      ..quadraticBezierTo(cx, h * 0.445, cx + w * 0.072, h * 0.485)
      ..quadraticBezierTo(cx, isSmiling ? h * 0.585 : h * 0.565, cx - w * 0.072, h * 0.485)
      ..close();
    canvas.drawPath(beakPath, Paint()..color = amber);
    if (isSmiling) {
      canvas.drawPath(
        Path()
          ..moveTo(cx - w * 0.048, h * 0.505)
          ..quadraticBezierTo(cx, h * 0.565, cx + w * 0.048, h * 0.505)
          ..close(),
        Paint()..color = const Color(0xFFD96B52),
      );
    }
    canvas.drawPath(
      Path()
        ..moveTo(cx - w * 0.056, h * 0.50)
        ..quadraticBezierTo(cx, isSmiling ? h * 0.565 : h * 0.545, cx + w * 0.056, h * 0.50),
      Paint()
        ..color = amberDark
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.015
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _PenguinMascotPainter oldDelegate) =>
      oldDelegate.mood != mood ||
      oldDelegate.isBlinking != isBlinking ||
      oldDelegate.leafSway != leafSway ||
      oldDelegate.idleSway != idleSway ||
      oldDelegate.waveAngle != waveAngle;
}
