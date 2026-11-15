import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/game_theme.dart';
import '../../providers/app_providers.dart';
import '../../services/feedback_service.dart';
import 'tactile_widgets.dart';

class SpotlightTutorialOverlay extends ConsumerStatefulWidget {
  final GlobalKey petKey;
  final GlobalKey habitKey;
  final GlobalKey feedKey;
  final VoidCallback onDismiss;

  const SpotlightTutorialOverlay({
    super.key,
    required this.petKey,
    required this.habitKey,
    required this.feedKey,
    required this.onDismiss,
  });

  @override
  ConsumerState<SpotlightTutorialOverlay> createState() =>
      _SpotlightTutorialOverlayState();
}

class _SpotlightTutorialOverlayState extends ConsumerState<SpotlightTutorialOverlay> {
  int _currentStep = 0; // 0: Pet Ring, 1: Habit Card, 2: Feed Button

  static const _steps = [
    _TutorialStepData(
      badge: 'STEP 1 OF 3',
      title: 'Meet Your Companion',
      description:
          'Your woodland pet grows, levels up, and evolves as you stay consistent. Tap them anytime to play and celebrate your streaks!',
      target: _SpotlightTarget.pet,
    ),
    _TutorialStepData(
      badge: 'STEP 2 OF 3',
      title: 'Complete Daily Rituals',
      description:
          'Check off mindful habits like hydration, reading, or movement. Checking habits builds your streak and stores delicious food treats!',
      target: _SpotlightTarget.habit,
    ),
    _TutorialStepData(
      badge: 'STEP 3 OF 3',
      title: 'Feed & Level Up',
      description:
          'Feed stored treats to your companion to raise their mood, fill their XP halo, and unlock wonderful woodland evolutions!',
      target: _SpotlightTarget.feed,
    ),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _ensureTargetVisible(_steps[_currentStep].target, onDone: () {
        if (mounted) setState(() {});
      });
    });
  }

  GlobalKey _getKey(_SpotlightTarget target) {
    switch (target) {
      case _SpotlightTarget.pet:
        return widget.petKey;
      case _SpotlightTarget.habit:
        return widget.habitKey;
      case _SpotlightTarget.feed:
        return widget.feedKey;
    }
  }

  void _ensureTargetVisible(_SpotlightTarget target, {VoidCallback? onDone}) {
    final key = _getKey(target);
    final ctx = key.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOutCubic,
        alignment: 0.35,
      ).then((_) {
        Future.delayed(const Duration(milliseconds: 60), () {
          if (mounted) {
            onDone?.call();
          }
        });
      });
    } else {
      onDone?.call();
    }
  }

  Rect? _getTargetRect(_SpotlightTarget target) {
    final key = _getKey(target);
    final renderBox = key.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null || !renderBox.hasSize) return null;

    final translation = renderBox.localToGlobal(Offset.zero);
    return translation & renderBox.size;
  }

  void _onNext() {
    FeedbackService.lightTap();
    if (_currentStep < _steps.length - 1) {
      setState(() => _currentStep++);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _ensureTargetVisible(_steps[_currentStep].target, onDone: () {
          if (mounted) setState(() {});
        });
      });
    } else {
      _finish();
    }
  }

  void _onBack() {
    if (_currentStep > 0) {
      FeedbackService.lightTap();
      setState(() => _currentStep--);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _ensureTargetVisible(_steps[_currentStep].target, onDone: () {
          if (mounted) setState(() {});
        });
      });
    }
  }

  void _finish() {
    FeedbackService.levelUp();
    ref.read(storageServiceProvider).saveHasSeenTutorial(true);
    widget.onDismiss();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final stepData = _steps[_currentStep];
    final targetRect = _getTargetRect(stepData.target);
    final screenSize = MediaQuery.of(context).size;

    return Stack(
      children: [
        // Cutout Backdrop
        GestureDetector(
          onTap: _onNext,
          behavior: HitTestBehavior.opaque,
          child: CustomPaint(
            size: screenSize,
            painter: _SpotlightHolePainter(
              targetRect: targetRect,
              padding: const EdgeInsets.all(8),
              borderRadius: BorderRadius.circular(GameRadius.xl),
            ),
          ),
        ),

        // Skip button in top right
        SafeArea(
          child: Align(
            alignment: Alignment.topRight,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: TextButton.icon(
                onPressed: _finish,
                icon: const Icon(Icons.close_rounded, size: 18, color: Colors.white),
                label: const Text(
                  'Skip Guide',
                  style: TextStyle(
                    fontFamily: GameTextStyles.bodyFamily,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                style: TextButton.styleFrom(
                  backgroundColor: Colors.black45,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(GameRadius.pill),
                  ),
                ),
              ),
            ),
          ),
        ),

        // Tooltip Card positioned above or below target without obstructing
        _buildTooltipCard(context, targetRect, stepData, isDark),
      ],
    );
  }

  Widget _buildTooltipCard(
    BuildContext context,
    Rect? targetRect,
    _TutorialStepData data,
    bool isDark,
  ) {
    final screenSize = MediaQuery.of(context).size;
    final cardBg = isDark ? const Color(0xFF18201C) : Colors.white;
    final borderCol = isDark ? const Color(0xFF28362F) : const Color(0xFFE2DDD3);
    final textPri = isDark ? const Color(0xFFF1F5F2) : const Color(0xFF16241C);
    final textSec = isDark ? const Color(0xFF98AAA0) : const Color(0xFF5A6B60);

    final bool placeBelow = (targetRect == null) || (targetRect.center.dy < screenSize.height * 0.50);

    return Positioned(
      left: 20,
      right: 20,
      top: placeBelow
          ? ((targetRect?.bottom ?? screenSize.height * 0.35) + 16).clamp(60.0, screenSize.height - 230)
          : null,
      bottom: !placeBelow
          ? (screenSize.height - targetRect!.top + 16).clamp(20.0, screenSize.height - 220)
          : null,
      child: Material(
        color: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(GameRadius.xl),
            border: Border(
              top: BorderSide(color: borderCol, width: 1.5),
              left: BorderSide(color: borderCol, width: 1.5),
              right: BorderSide(color: borderCol, width: 1.5),
              bottom: BorderSide(
                color: isDark ? const Color(0xFF0C100E) : const Color(0xFFD5CFC4),
                width: 3.5,
              ),
            ),
            boxShadow: const [
              BoxShadow(
                color: Colors.black54,
                blurRadius: 24,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF1E2E26)
                          : const Color(0xFFEBF5EE),
                      borderRadius: BorderRadius.circular(GameRadius.pill),
                      border: Border.all(
                        color: isDark ? const Color(0xFF68B684) : const Color(0xFF2D6A4F),
                        width: 1.0,
                      ),
                    ),
                    child: Text(
                      data.badge,
                      style: TextStyle(
                        fontFamily: GameTextStyles.monoFamily,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: isDark ? const Color(0xFF68B684) : const Color(0xFF2D6A4F),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      Row(
                        children: List.generate(_steps.length, (i) => Container(
                          margin: const EdgeInsets.only(right: 5),
                          width: i == _currentStep ? 16 : 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: i == _currentStep
                                ? (isDark ? const Color(0xFF68B684) : const Color(0xFF2D6A4F))
                                : (isDark ? Colors.white24 : Colors.black12),
                            borderRadius: BorderRadius.circular(3),
                          ),
                        )),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${_currentStep + 1} / ${_steps.length}',
                        style: TextStyle(
                          fontFamily: GameTextStyles.monoFamily,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: textSec,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                data.title,
                style: TextStyle(
                  fontFamily: GameTextStyles.displayFamily,
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  color: textPri,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                data.description,
                style: TextStyle(
                  fontFamily: GameTextStyles.bodyFamily,
                  fontSize: 13.5,
                  height: 1.45,
                  color: textSec,
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  if (_currentStep > 0) ...[
                    SizedBox(
                      height: 46,
                      child: OutlinedButton(
                        onPressed: _onBack,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: textPri,
                          side: BorderSide(color: borderCol, width: 1.5),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(GameRadius.lg),
                          ),
                        ),
                        child: const Text('Back'),
                      ),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: TactileButton(
                      text: _currentStep == _steps.length - 1 ? "GOT IT! LET'S GO" : 'NEXT →',
                      height: 46,
                      onPressed: _onNext,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

enum _SpotlightTarget { pet, habit, feed }

class _TutorialStepData {
  final String badge;
  final String title;
  final String description;
  final _SpotlightTarget target;

  const _TutorialStepData({
    required this.badge,
    required this.title,
    required this.description,
    required this.target,
  });
}

class _SpotlightHolePainter extends CustomPainter {
  final Rect? targetRect;
  final EdgeInsets padding;
  final BorderRadius borderRadius;

  _SpotlightHolePainter({
    required this.targetRect,
    required this.padding,
    required this.borderRadius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()..color = const Color(0xCC000000);

    if (targetRect == null) {
      canvas.drawRect(Offset.zero & size, bgPaint);
      return;
    }

    final paddedRect = Rect.fromLTRB(
      (targetRect!.left - padding.left).clamp(0, size.width),
      (targetRect!.top - padding.top).clamp(0, size.height),
      (targetRect!.right + padding.right).clamp(0, size.width),
      (targetRect!.bottom + padding.bottom).clamp(0, size.height),
    );

    final rrect = borderRadius.toRRect(paddedRect);

    // Save layer to blend with cutout
    canvas.saveLayer(Offset.zero & size, Paint());
    canvas.drawRect(Offset.zero & size, bgPaint);

    final clearPaint = Paint()..blendMode = BlendMode.clear;
    canvas.drawRRect(rrect, clearPaint);

    // Glowing subtle woodland outline around hole
    final borderPaint = Paint()
      ..color = const Color(0xFF68B684).withValues(alpha: 0.8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    canvas.drawRRect(rrect, borderPaint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SpotlightHolePainter oldDelegate) {
    return oldDelegate.targetRect != targetRect;
  }
}
