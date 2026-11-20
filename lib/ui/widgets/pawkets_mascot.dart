import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../../core/theme/game_theme.dart';

enum MascotMood { calm, waving, curious, happy, cheering }

/// Pip — the recognizable Botanical Sage mascot of Pawkets.
/// Features a rounded forest-sage silhouette, warm cream face mask,
/// expressive blinking eyes, rosy cheeks, and a signature two-leaf sprout.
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
      duration: const Duration(milliseconds: 3600),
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
        final bob = math.sin(t * math.pi * 2) * (widget.size * 0.022);
        // Natural quick blink around t = 0.78..0.84
        final isBlinking = t > 0.78 && t < 0.84;
        final leafSway = math.sin(t * math.pi * 2 + 0.6) * 0.08;
        final waveAngle = widget.mood == MascotMood.waving ||
                widget.mood == MascotMood.cheering
            ? math.sin(t * math.pi * 4) * 0.18
            : 0.0;

        return Transform.translate(
          offset: Offset(0, bob),
          child: SizedBox(
            width: widget.size,
            height: widget.size,
            child: CustomPaint(
              painter: _PawketsMascotPainter(
                mood: widget.mood,
                isBlinking: isBlinking,
                leafSway: leafSway,
                waveAngle: waveAngle,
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
        PawketsMascot(size: mascotSize, mood: mood),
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
                  color: GameTheme.borderBottomOf(isDark).withValues(alpha: 0.45),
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

class _PawketsMascotPainter extends CustomPainter {
  final MascotMood mood;
  final bool isBlinking;
  final double leafSway;
  final double waveAngle;

  const _PawketsMascotPainter({
    required this.mood,
    required this.isBlinking,
    required this.leafSway,
    required this.waveAngle,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w * 0.50;

    // 1. Signature Sprout on head
    canvas.save();
    canvas.translate(cx, h * 0.25);
    canvas.rotate(leafSway);

    final stemPaint = Paint()
      ..color = const Color(0xFF355D41)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.042
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      Path()
        ..moveTo(0, 0)
        ..quadraticBezierTo(-w * 0.015, -h * 0.09, 0, -h * 0.16),
      stemPaint,
    );

    // Left sage leaf
    canvas.drawPath(
      Path()
        ..moveTo(0, -h * 0.11)
        ..cubicTo(-w * 0.12, -h * 0.12, -w * 0.17, -h * 0.19, -w * 0.12, -h * 0.22)
        ..cubicTo(-w * 0.05, -h * 0.23, 0, -h * 0.17, 0, -h * 0.11)
        ..close(),
      Paint()..color = const Color(0xFF83B891),
    );

    // Right golden-amber sprout leaf
    canvas.drawPath(
      Path()
        ..moveTo(0, -h * 0.13)
        ..cubicTo(w * 0.11, -h * 0.15, w * 0.16, -h * 0.22, w * 0.11, -h * 0.24)
        ..cubicTo(w * 0.04, -h * 0.24, 0, -h * 0.19, 0, -h * 0.13)
        ..close(),
      Paint()..color = const Color(0xFFE5BA5C),
    );
    canvas.restore();

    // 2. Cute rounded tufted ears
    final sageBody = const Color(0xFF4A7C59);
    final sageHighlight = const Color(0xFF639973);
    final sageDeep = const Color(0xFF355D41);

    void drawEar(double dir) {
      final ear = Path()
        ..moveTo(cx + dir * w * 0.16, h * 0.30)
        ..quadraticBezierTo(
          cx + dir * w * 0.35,
          h * 0.16,
          cx + dir * w * 0.36,
          h * 0.34,
        )
        ..quadraticBezierTo(
          cx + dir * w * 0.35,
          h * 0.44,
          cx + dir * w * 0.24,
          h * 0.45,
        )
        ..close();
      canvas.drawPath(ear, Paint()..color = sageBody);
      canvas.drawCircle(
        Offset(cx + dir * w * 0.28, h * 0.31),
        w * 0.045,
        Paint()..color = const Color(0xFFA7CCB2),
      );
    }

    drawEar(-1);
    drawEar(1);

    // 3. Waving / cheering little wing-paw on the right
    if (mood == MascotMood.waving || mood == MascotMood.cheering) {
      canvas.save();
      canvas.translate(cx + w * 0.31, h * 0.65);
      canvas.rotate(-0.55 + waveAngle);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(w * 0.05, -h * 0.04),
            width: w * 0.17,
            height: h * 0.11,
          ),
          Radius.circular(w * 0.06),
        ),
        Paint()..color = sageDeep,
      );
      canvas.restore();
    }

    // 4. Rounded chubby botanical body/head silhouette
    final bodyRect = Rect.fromCenter(
      center: Offset(cx, h * 0.57),
      width: w * 0.68,
      height: h * 0.64,
    );
    final bodyPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [sageHighlight, sageBody, sageDeep],
        stops: const [0.0, 0.55, 1.0],
      ).createShader(bodyRect);

    final bodyPath = Path()
      ..addRRect(
        RRect.fromRectAndRadius(bodyRect, Radius.circular(w * 0.31)),
      );
    canvas.drawPath(bodyPath, bodyPaint);

    // 5. Warm Cream Face Mask (Duo-inspired high-contrast readable face)
    final maskColor = const Color(0xFFF6F7F2);
    final maskPaint = Paint()..color = maskColor;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx - w * 0.125, h * 0.50),
        width: w * 0.27,
        height: h * 0.25,
      ),
      maskPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx + w * 0.125, h * 0.50),
        width: w * 0.27,
        height: h * 0.25,
      ),
      maskPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, h * 0.62),
        width: w * 0.44,
        height: h * 0.28,
      ),
      maskPaint,
    );

    // Little sage belly leaf badge
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, h * 0.77),
        width: w * 0.10,
        height: h * 0.06,
      ),
      Paint()..color = const Color(0xFFD5E6D9),
    );

    // 6. Rosy apricot cheeks
    final cheekPaint = Paint()
      ..color = const Color(0xFFE79C8D).withValues(alpha: 0.55);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx - w * 0.20, h * 0.59),
        width: w * 0.09,
        height: h * 0.055,
      ),
      cheekPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx + w * 0.20, h * 0.59),
        width: w * 0.09,
        height: h * 0.055,
      ),
      cheekPaint,
    );

    // 7. Expressive Eyes
    final ink = const Color(0xFF1E2420);
    if (isBlinking || mood == MascotMood.happy || mood == MascotMood.cheering) {
      final arcPaint = Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.034
        ..strokeCap = StrokeCap.round;

      if (isBlinking) {
        canvas.drawLine(
          Offset(cx - w * 0.18, h * 0.50),
          Offset(cx - w * 0.07, h * 0.50),
          arcPaint,
        );
        canvas.drawLine(
          Offset(cx + w * 0.07, h * 0.50),
          Offset(cx + w * 0.18, h * 0.50),
          arcPaint,
        );
      } else {
        // Happy curved arcs
        canvas.drawPath(
          Path()
            ..moveTo(cx - w * 0.18, h * 0.51)
            ..quadraticBezierTo(cx - w * 0.125, h * 0.44, cx - w * 0.07, h * 0.51),
          arcPaint,
        );
        canvas.drawPath(
          Path()
            ..moveTo(cx + w * 0.07, h * 0.51)
            ..quadraticBezierTo(cx + w * 0.125, h * 0.44, cx + w * 0.18, h * 0.51),
          arcPaint,
        );
      }
    } else {
      void drawEye(double ex, double ey) {
        canvas.drawCircle(Offset(ex, ey), w * 0.068, Paint()..color = ink);
        // Crisp primary catchlight
        canvas.drawCircle(
          Offset(ex - w * 0.022, ey - h * 0.022),
          w * 0.024,
          Paint()..color = Colors.white,
        );
        // Secondary tiny sparkle
        canvas.drawCircle(
          Offset(ex + w * 0.020, ey + h * 0.020),
          w * 0.011,
          Paint()..color = Colors.white.withValues(alpha: 0.75),
        );
      }

      final eyeY = mood == MascotMood.curious ? h * 0.49 : h * 0.50;
      drawEye(cx - w * 0.125, eyeY);
      drawEye(cx + w * 0.125, eyeY);
    }

    // 8. Cute warm amber beak/nose + gentle smile
    final nosePath = Path()
      ..moveTo(cx - w * 0.038, h * 0.55)
      ..lineTo(cx + w * 0.038, h * 0.55)
      ..quadraticBezierTo(cx, h * 0.60, cx - w * 0.038, h * 0.55)
      ..close();
    canvas.drawPath(nosePath, Paint()..color = const Color(0xFFD9943B));

    final smilePaint = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.024
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      Path()
        ..moveTo(cx - w * 0.055, h * 0.61)
        ..quadraticBezierTo(cx, h * 0.65, cx + w * 0.055, h * 0.61),
      smilePaint,
    );

    // 9. Tiny grounded feet
    final footPaint = Paint()..color = const Color(0xFFD9943B);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx - w * 0.12, h * 0.88),
        width: w * 0.11,
        height: h * 0.055,
      ),
      footPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx + w * 0.12, h * 0.88),
        width: w * 0.11,
        height: h * 0.055,
      ),
      footPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _PawketsMascotPainter oldDelegate) =>
      oldDelegate.mood != mood ||
      oldDelegate.isBlinking != isBlinking ||
      oldDelegate.leafSway != leafSway ||
      oldDelegate.waveAngle != waveAngle;
}
