import 'package:flutter/material.dart';

import '../../core/theme/game_theme.dart';
import '../../services/feedback_service.dart';
import 'pawkets_mascot.dart';
import 'tactile_widgets.dart';

class SpotlightStep {
  final GlobalKey targetKey;
  final String title;
  final String message;
  final MascotMood mood;
  final double borderRadius;
  final double inflate;

  const SpotlightStep({
    required this.targetKey,
    required this.title,
    required this.message,
    this.mood = MascotMood.waving,
    this.borderRadius = 24,
    this.inflate = 6,
  });
}

/// Interactive animated spotlight tutorial guided by Pip.
/// Smoothly animates a rounded cutout around each target widget on screen.
class PipSpotlightTutorial extends StatefulWidget {
  final List<SpotlightStep> steps;
  final VoidCallback onComplete;

  const PipSpotlightTutorial({
    super.key,
    required this.steps,
    required this.onComplete,
  });

  @override
  State<PipSpotlightTutorial> createState() => _PipSpotlightTutorialState();
}

class _PipSpotlightTutorialState extends State<PipSpotlightTutorial>
    with TickerProviderStateMixin {
  int _index = 0;
  Rect? _currentRect;
  Rect? _previousRect;
  double? _previousRadius;
  late final AnimationController _animCtl;
  late final Animation<double> _curve;
  late final AnimationController _enterCtl;
  late final Animation<double> _enterFade;
  late final Animation<double> _enterScale;

  @override
  void initState() {
    super.initState();
    _animCtl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
    );
    _curve = CurvedAnimation(
      parent: _animCtl,
      curve: Curves.easeOutCubic,
    );
    _enterCtl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );
    _enterFade = CurvedAnimation(
      parent: _enterCtl,
      curve: Curves.easeOutCubic,
    );
    _enterScale = Tween<double>(begin: 0.94, end: 1.0).animate(
      CurvedAnimation(parent: _enterCtl, curve: Curves.easeOutCubic),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => _measureCurrent());
  }

  @override
  void dispose() {
    _animCtl.dispose();
    _enterCtl.dispose();
    super.dispose();
  }

  void _measureCurrent() {
    if (!mounted || _index >= widget.steps.length) return;
    final key = widget.steps[_index].targetKey;
    final ctx = key.currentContext;
    if (ctx == null) {
      // Skip unmounted step cleanly
      if (_index < widget.steps.length - 1) {
        setState(() => _index++);
        WidgetsBinding.instance.addPostFrameCallback((_) => _measureCurrent());
      } else {
        widget.onComplete();
      }
      return;
    }
    final box = ctx.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    final pos = box.localToGlobal(Offset.zero);
    final nextRect = (pos & box.size).inflate(widget.steps[_index].inflate);
    final isFirst = _currentRect == null;
    setState(() {
      _previousRect = _currentRect ?? nextRect;
      _previousRadius ??= widget.steps[_index].borderRadius;
      _currentRect = nextRect;
    });
    if (isFirst) {
      _animCtl.value = 1.0;
      _enterCtl.forward(from: 0.0);
    } else {
      _animCtl.forward(from: 0.0);
    }
  }

  bool _isDismissing = false;

  Future<void> _finishTutorial() async {
    if (_isDismissing) return;
    _isDismissing = true;
    FeedbackService.lightTap();
    await _enterCtl.reverse();
    if (mounted) {
      widget.onComplete();
    }
  }

  void _next() {
    FeedbackService.lightTap();
    if (_index < widget.steps.length - 1) {
      _previousRadius = widget.steps[_index].borderRadius;
      setState(() => _index++);
      WidgetsBinding.instance.addPostFrameCallback((_) => _measureCurrent());
    } else {
      _finishTutorial();
    }
  }

  void _previous() {
    FeedbackService.lightTap();
    if (_index > 0) {
      _previousRadius = widget.steps[_index].borderRadius;
      setState(() => _index--);
      WidgetsBinding.instance.addPostFrameCallback((_) => _measureCurrent());
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final screenH = MediaQuery.sizeOf(context).height;
    final safeBottom = MediaQuery.paddingOf(context).bottom;
    final safeTop = MediaQuery.paddingOf(context).top;
    final targetRect = _currentRect;
    if (targetRect == null) {
      return const SizedBox.shrink();
    }
    final step = widget.steps[_index];
    final placeCardBelow = targetRect.center.dy < screenH * 0.52;

    return FadeTransition(
      opacity: _enterFade,
      child: Material(
        color: Colors.transparent,
        child: Stack(
        children: [
          // Animated spotlight scrim
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _next,
              child: AnimatedBuilder(
                animation: _curve,
                builder: (context, _) {
                  final rect = Rect.lerp(
                    _previousRect ?? targetRect,
                    targetRect,
                    _curve.value,
                  );
                  final r = (_previousRadius ?? step.borderRadius) +
                      (step.borderRadius - (_previousRadius ?? step.borderRadius)) *
                          _curve.value;
                  return RepaintBoundary(
                    child: CustomPaint(
                      painter: _SpotlightScrimPainter(
                        holeRect: rect,
                        radius: r,
                        scrimColor: Colors.black.withValues(alpha: 0.68),
                        ringColor: GameTheme.primaryLight,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),

          // Pip guide card positioned cleanly away from the spotlight target
          AnimatedPositioned(
            duration: const Duration(milliseconds: 320),
            curve: Curves.easeOutCubic,
            left: 20,
            right: 20,
            top: placeCardBelow
                ? (targetRect.bottom + (_index == 0 ? 32.0 : 16.0))
                    .clamp(safeTop + 16.0, screenH - 260.0)
                : null,
            bottom: placeCardBelow
                ? null
                : (screenH - targetRect.top + 16.0)
                    .clamp(safeBottom + 20.0, screenH - 260.0),
            child: ScaleTransition(
              scale: _enterScale,
              child: Container(
                padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: GameTheme.surfaceOf(isDark),
                borderRadius: BorderRadius.circular(GameRadius.xl),
                border: Border.all(
                  color: GameTheme.primaryOf(isDark).withValues(alpha: 0.45),
                  width: 1.4,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.28),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      PawketsMascot(size: 56, mood: step.mood),
                      const SizedBox(width: 12),
                      Expanded(
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 200),
                          child: Column(
                            key: ValueKey(_index),
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                step.title,
                                style: TextStyle(
                                  fontFamily: GameTextStyles.displayFamily,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: GameTheme.textPrimaryOf(isDark),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                step.message,
                                style: TextStyle(
                                  fontFamily: GameTextStyles.bodyFamily,
                                  fontSize: 13,
                                  height: 1.38,
                                  color: GameTheme.textSecondaryOf(isDark),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      // On narrow cards the dots plus Skip/Next exceed the
                      // available width; drop the dots there (the step
                      // position is still obvious from the card content).
                      final showDots = constraints.maxWidth >= 300;
                      return Row(
                    children: [
                      if (showDots)
                      Row(
                        children: List.generate(widget.steps.length, (i) {
                          final active = i == _index;
                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            margin: const EdgeInsets.only(right: 5),
                            width: active ? 18 : 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: active
                                  ? GameTheme.primaryOf(isDark)
                                  : GameTheme.borderOf(isDark),
                              borderRadius: BorderRadius.circular(3),
                            ),
                          );
                        }),
                      ),
                      const Spacer(),
                      if (_index > 0) ...[
                        TextButton(
                          onPressed: _previous,
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            minimumSize: const Size(48, 36),
                          ),
                          child: Text(
                            'Back',
                            style: TextStyle(
                              fontFamily: GameTextStyles.bodyFamily,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: GameTheme.textSecondaryOf(isDark),
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                      ],
                      if (_index < widget.steps.length - 1)
                        TextButton(
                          onPressed: _finishTutorial,
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            minimumSize: const Size(48, 36),
                          ),
                          child: Text(
                            'Skip',
                            style: TextStyle(
                              fontFamily: GameTextStyles.bodyFamily,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: GameTheme.textSecondaryOf(isDark),
                            ),
                          ),
                        ),
                      const SizedBox(width: 6),
                      Container(
                        constraints: const BoxConstraints(minWidth: 108),
                        child: TactileButton(
                          text: _index == widget.steps.length - 1
                              ? "Let's Go"
                              : 'Next',
                          icon: Icon(
                            _index == widget.steps.length - 1
                                ? Icons.check_circle_rounded
                                : Icons.arrow_forward_rounded,
                            size: 16,
                            color: GameTheme.onPrimaryOf(isDark),
                          ),
                          height: 42,
                          onPressed: _next,
                        ),
                      ),
                    ],
                      );
                    },
                  ),
                ],
              ),
              ),
            ),
          ),
        ],
        ),
      ),
    );
  }
}

class _SpotlightScrimPainter extends CustomPainter {
  final Rect? holeRect;
  final double radius;
  final Color scrimColor;
  final Color ringColor;

  const _SpotlightScrimPainter({
    required this.holeRect,
    required this.radius,
    required this.scrimColor,
    required this.ringColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (holeRect == null) {
      canvas.drawRect(Offset.zero & size, Paint()..color = scrimColor);
      return;
    }

    final maxR = (holeRect!.width < holeRect!.height
            ? holeRect!.width
            : holeRect!.height) /
        2.0;
    final isCircle = radius >= maxR - 1.0 &&
        (holeRect!.width - holeRect!.height).abs() < 4.0;
    final ringPaint = Paint()
      ..color = ringColor.withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    if (isCircle) {
      final overlay = Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(Offset.zero & size)
        ..addOval(holeRect!);
      canvas.drawPath(overlay, Paint()..color = scrimColor);
      canvas.drawOval(holeRect!, ringPaint);
    } else {
      final clampedR = radius > maxR - 1.0 ? (maxR - 1.0).clamp(0.0, maxR) : radius;
      final holeRRect =
          RRect.fromRectAndRadius(holeRect!, Radius.circular(clampedR));
      final overlay = Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(Offset.zero & size)
        ..addRRect(holeRRect);
      canvas.drawPath(overlay, Paint()..color = scrimColor);
      canvas.drawRRect(holeRRect, ringPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _SpotlightScrimPainter oldDelegate) =>
      oldDelegate.holeRect != holeRect ||
      oldDelegate.radius != radius ||
      oldDelegate.scrimColor != scrimColor;
}
