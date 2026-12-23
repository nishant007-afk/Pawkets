import 'package:flutter/material.dart';

import '../../core/theme/game_theme.dart';
import '../../services/feedback_service.dart';

/// Celebrates streak milestones (7, 30, 100, 365 days).
/// Uses reserved, dramatic animations only for landmark days.
class MilestoneCelebration extends StatefulWidget {
  final int streakDays;
  final String petName;
  final VoidCallback onDismiss;

  const MilestoneCelebration({
    super.key,
    required this.streakDays,
    required this.petName,
    required this.onDismiss,
  });

  static void show(
    BuildContext context, {
    required int streakDays,
    required String petName,
  }) {
    GameTheme.showSmoothDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => MilestoneCelebration(
        streakDays: streakDays,
        petName: petName,
        onDismiss: () => Navigator.of(ctx).pop(),
      ),
    );
  }

  @override
  State<MilestoneCelebration> createState() => _MilestoneCelebrationState();
}

class _MilestoneCelebrationState extends State<MilestoneCelebration>
    with TickerProviderStateMixin {
  late AnimationController _scaleController;
  late AnimationController _glowController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _glowAnimation;

  @override
  void initState() {
    super.initState();
    FeedbackService.levelUp();

    _scaleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );

    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(
        parent: _scaleController,
        curve: Curves.easeOutBack,
      ),
    );

    _glowAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _glowController, curve: Curves.easeInOut),
    );

    _scaleController.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion) {
      _glowController.stop();
      _glowController.value = 0.5;
    } else if (!_glowController.isAnimating) {
      _glowController.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _scaleController.dispose();
    _glowController.dispose();
    super.dispose();
  }

  String get _title {
    if (widget.streakDays >= 100) return '100-Day Streak!';
    if (widget.streakDays >= 50) return '50-Day Streak!';
    if (widget.streakDays >= 30) return 'One Month Strong!';
    if (widget.streakDays >= 10) return '10-Day Streak!';
    if (widget.streakDays == 7) return 'One Week!';
    if (widget.streakDays == 1) return 'First Spark!';
    return '${widget.streakDays}-Day Streak!';
  }

  String get _subtitle {
    if (widget.streakDays >= 100) {
      return '100 days of showing up. ${widget.petName} is thriving with you.';
    }
    if (widget.streakDays >= 50) {
      return '50 days strong! ${widget.petName} is glowing from your consistency.';
    }
    if (widget.streakDays >= 10) {
      return '10 days in a row! ${widget.petName} loves your daily rhythm.';
    }
    if (widget.streakDays == 1) {
      return 'Day 1 lit! Every great streak starts with one small habit.';
    }
    return '${widget.streakDays} days! ${widget.petName} can feel your dedication.';
  }

  IconData get _milestoneIcon {
    if (widget.streakDays >= 365) return Icons.workspace_premium_rounded;
    if (widget.streakDays >= 100) return Icons.military_tech_rounded;
    if (widget.streakDays >= 30) return Icons.local_fire_department_rounded;
    return Icons.auto_awesome_rounded;
  }

  Color get _accentColor {
    if (widget.streakDays >= 365) return const Color(0xFFD4A843);
    if (widget.streakDays >= 100) return const Color(0xFF8B5CF6);
    if (widget.streakDays >= 30) return GameTheme.accentGold;
    return GameTheme.primary;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Dialog(
      backgroundColor: Colors.transparent,
      child: AnimatedBuilder(
        animation: Listenable.merge([_scaleAnimation, _glowAnimation]),
        builder: (context, child) {
          return Container(
            margin: const EdgeInsets.all(24),
            padding: EdgeInsets.all(
              MediaQuery.of(context).size.width < 360 ? 20 : 32,
            ),
            decoration: BoxDecoration(
              color: GameTheme.surfaceOf(isDark),
              borderRadius: BorderRadius.circular(GameRadius.xxl),
              border: Border.all(
                color: _accentColor.withValues(
                  alpha: 0.3 + _glowAnimation.value * 0.2,
                ),
                width: 2,
              ),
              boxShadow: [
                BoxShadow(
                  color: _accentColor.withValues(
                    alpha: 0.15 + _glowAnimation.value * 0.1,
                  ),
                  blurRadius: 20,
                  spreadRadius: 2,
                ),
              ],
            ),
            // Max-height + scroll for landscape/split-screen instead of a
            // non-scrollable Column that overflows short screens.
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.85,
              ),
              child: SingleChildScrollView(
                child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Transform.scale(
                  scale: _scaleAnimation.value,
                  child: Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: _accentColor.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: _accentColor.withValues(alpha: 0.4),
                        width: 2,
                      ),
                    ),
                    child: Icon(_milestoneIcon, size: 40, color: _accentColor),
                  ),
                ),
                  const SizedBox(height: 18),
                  Text(
                    _title,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: GameTextStyles.displayFamily,
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: _accentColor,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${widget.streakDays}-day streak',
                    style: TextStyle(
                      fontFamily: GameTextStyles.monoFamily,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: isDark
                          ? GameTheme.darkTextPrimary
                          : GameTheme.lightTextPrimary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _subtitle,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: GameTextStyles.bodyFamily,
                      fontSize: 15,
                      height: 1.5,
                      color: isDark
                          ? GameTheme.darkTextSecondary
                          : GameTheme.lightTextSecondary,
                    ),
                  ),
                  const SizedBox(height: 24),
                  GestureDetector(
                    onTap: () {
                      FeedbackService.lightTap();
                      widget.onDismiss();
                    },
                    child: Container(
                      width: double.infinity,
                      constraints: const BoxConstraints(minHeight: 48),
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        color: _accentColor,
                        borderRadius: BorderRadius.circular(GameRadius.lg),
                      ),
                      child: const Text(
                        'Keep Going!',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: GameTextStyles.bodyFamily,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              ),
              ),
            );
          },
        ),
      );
    }
  }

  /// Shows milestone celebration if the current streak is a landmark day.
  bool showMilestoneIfNeeded({
    required BuildContext context,
    required int streakDays,
    required String petName,
  }) {
    const milestones = [7, 14, 30, 50, 100, 365];
    if (!milestones.contains(streakDays)) return false;

    GameTheme.showSmoothDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => MilestoneCelebration(
        streakDays: streakDays,
        petName: petName,
        onDismiss: () => Navigator.of(context).pop(),
      ),
    );
    return true;
  }
