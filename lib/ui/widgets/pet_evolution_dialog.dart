import 'package:flutter/material.dart';

import '../../models/pet.dart';
import '../../core/theme/game_theme.dart';
import '../../services/feedback_service.dart';
import 'pet_canvas.dart';

class PetEvolutionDialog extends StatefulWidget {
  final Pet pet;
  final LevelUpEvent event;

  const PetEvolutionDialog({super.key, required this.pet, required this.event});

  static Future<void> show(
    BuildContext context, {
    required Pet pet,
    required LevelUpEvent event,
  }) {
    return showGeneralDialog(
      context: context,
      barrierDismissible: false,
      barrierLabel: 'Pet Evolution',
      barrierColor: Colors.black87,
      transitionDuration: const Duration(milliseconds: 350),
      pageBuilder: (ctx, anim1, anim2) =>
          PetEvolutionDialog(pet: pet, event: event),
      transitionBuilder: (ctx, anim1, anim2, child) {
        final curved = CurvedAnimation(
          parent: anim1,
          curve: GameMotion.standard,
        );
        return ScaleTransition(
          scale: curved,
          child: FadeTransition(opacity: anim1, child: child),
        );
      },
    );
  }

  @override
  State<PetEvolutionDialog> createState() => _PetEvolutionDialogState();
}

class _PetEvolutionDialogState extends State<PetEvolutionDialog>
    with TickerProviderStateMixin {
  late AnimationController _revealController;
  late Animation<double> _revealScaleAnim;

  late AnimationController _sparkleController;

  bool _hasFlashed = false;

  @override
  void initState() {
    super.initState();

    // Scale reveal of new stage
    _revealController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
    _revealScaleAnim = Tween<double>(begin: 0.88, end: 1.0).animate(
      CurvedAnimation(parent: _revealController, curve: GameMotion.standard),
    );

    // Subtle sparkle effect
    _sparkleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    if (widget.event.isStageEvolution) {
      _runEvolutionSequence();
    }
  }

  Future<void> _runEvolutionSequence() async {
    // Brief build-up
    await Future.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;

    setState(() => _hasFlashed = true);

    // Reveal the new form
    _revealController.forward();

    // Subtle sparkle
    _sparkleController.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Reduced motion: skip the build-up delay and the reveal/sparkle
    // sweep, landing directly on the new form.
    if (widget.event.isStageEvolution &&
        MediaQuery.disableAnimationsOf(context)) {
      _hasFlashed = true;
      _revealController.value = 1;
      _sparkleController.value = 1;
    }
  }

  @override
  void dispose() {
    _revealController.dispose();
    _sparkleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEvolution = widget.event.isStageEvolution;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark
        ? GameTheme.darkTextPrimary
        : GameTheme.lightTextPrimary;
    final surfaceColor = isDark ? GameTheme.darkSurfaceCard : GameTheme.surface;
    final borderColor = isDark
        ? GameTheme.darkSurfaceBorder
        : GameTheme.surfaceBorder;
    final accentColor = isEvolution ? GameTheme.accentGold : GameTheme.primary;

    final shortScreen = MediaQuery.of(context).size.height < 500;
    final stageSize = shortScreen ? 120.0 : 180.0;

    return Center(
      child: Material(
        color: Colors.transparent,
        child: Container(
          // maxWidth (not fixed 324) + tighter margin on narrow phones.
          constraints: const BoxConstraints(maxWidth: 324),
          margin: EdgeInsets.symmetric(
            horizontal: MediaQuery.of(context).size.width < 360 ? 16 : 24,
          ),
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
          decoration: BoxDecoration(
            color: surfaceColor,
            borderRadius: BorderRadius.circular(GameRadius.xl),
            border: Border.all(
              color: accentColor.withValues(alpha: 0.5),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.12),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          // Max-height + scroll so ~500dp of content doesn't overflow in
          // landscape or split-screen.
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.85,
            ),
            child: SingleChildScrollView(
              child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Badge Header
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: accentColor.withValues(alpha: 0.4),
                    width: 1.0,
                  ),
                ),
                child: Text(
                  'LEVEL UP',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.0,
                    color: accentColor,
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Title
              Text(
                isEvolution
                    ? '${widget.pet.name} Has Evolved'
                    : '${widget.pet.name} Reached Level ${widget.event.newLevel}',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.5,
                  color: textPrimary,
                ),
              ),
              const SizedBox(height: 4),

              Text(
                isEvolution
                    ? '${widget.event.oldStage.title} -> ${widget.event.newStage.title}'
                    : 'Discipline Level Upgraded',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: accentColor,
                ),
              ),
              const SizedBox(height: 16),

              // Growth Circle - Clean & Simple
              SizedBox(
                width: stageSize,
                height: stageSize,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Subtle glow ring
                    if (isEvolution)
                      AnimatedBuilder(
                        animation: _sparkleController,
                        builder: (context, child) {
                          final t = _sparkleController.value;
                          final opacity = t < 0.5 ? t * 2 : (1 - t) * 2;
                          return Container(
                            width: stageSize - 10,
                            height: stageSize - 10,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: accentColor.withValues(
                                  alpha: opacity * 0.3,
                                ),
                                width: 2,
                              ),
                            ),
                          );
                        },
                      ),

                    // Pet scale reveal
                    AnimatedBuilder(
                      animation: isEvolution
                          ? _revealScaleAnim
                          : const AlwaysStoppedAnimation(1.0),
                      builder: (context, child) {
                        final scale = isEvolution && !_hasFlashed
                            ? 1.0
                            : _revealScaleAnim.value;
                        return Transform.scale(scale: scale, child: child);
                      },
                      child: PetCanvas(
                        pet: (isEvolution && !_hasFlashed)
                            ? widget.event.resultingPet.copyWith(
                                level: widget.event.oldLevel,
                                stage: widget.event.oldStage.stageNumber,
                              )
                            : widget.pet,
                        size: 150,
                        isEvolving: true,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Rewards Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: isDark ? GameTheme.darkSurface : GameTheme.canvas,
                  borderRadius: BorderRadius.circular(GameRadius.md),
                  border: Border.all(color: borderColor),
                ),
                child: Column(
                  children: [
                    _buildStatRow(
                      icon: Icons.bolt_rounded,
                      label: 'Habit XP Multiplier',
                      value: '+${(widget.event.newLevel * 3)}% Boost',
                      color: GameTheme.accentGold,
                      textColor: textPrimary,
                    ),
                    const SizedBox(height: 6),
                    _buildStatRow(
                      icon: Icons.favorite_rounded,
                      label: 'Happiness Capacity',
                      value: '100% Full',
                      color: GameTheme.accentRuby,
                      textColor: textPrimary,
                    ),
                    if (isEvolution) ...[
                      const SizedBox(height: 6),
                      _buildStatRow(
                        icon: Icons.auto_awesome_rounded,
                        label: 'Stage Mastery',
                        value: widget.event.newStage.title,
                        color: GameTheme.primary,
                        textColor: textPrimary,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Action Button
              SizedBox(
                width: double.infinity,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: GameTheme.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(GameRadius.md),
                    ),
                    elevation: 0,
                  ),
                  onPressed: () {
                    FeedbackService.lightTap();
                    Navigator.of(context).pop();
                  },
                  child: const Text(
                    'Continue',
                    style: TextStyle(
                      fontFamily: GameTextStyles.bodyFamily,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                ),
              ),
            ],
          ),
          ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatRow({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
    required Color textColor,
  }) {
    return Row(
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: textColor.withValues(alpha: 0.85),
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
      ],
    );
  }
}
