import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../models/pet.dart';
import '../../core/theme/game_theme.dart';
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
          curve: Curves.easeOutCubic,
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
  late AnimationController _runeRingController;
  late AnimationController _flashController;
  late AnimationController _revealController;
  late Animation<double> _flashAnim;
  late Animation<double> _revealScaleAnim;

  bool _hasFlashed = false;

  @override
  void initState() {
    super.initState();

    _runeRingController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..repeat();

    // Phase 2: white flash over 450ms
    _flashController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );
    _flashAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _flashController, curve: Curves.easeInOut),
    );

    // Phase 3: scale reveal of new stage over 650ms
    _revealController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
    _revealScaleAnim = Tween<double>(begin: 0.88, end: 1.0).animate(
      CurvedAnimation(parent: _revealController, curve: Curves.easeOutCubic),
    );

    if (widget.event.isStageEvolution) {
      _runEvolutionSequence();
    }
  }

  Future<void> _runEvolutionSequence() async {
    // Phase 1: build-up (focus energy)
    await Future.delayed(const Duration(milliseconds: 1400));
    if (!mounted) return;

    // Phase 2: flash forward
    await _flashController.forward();
    if (!mounted) return;

    setState(() => _hasFlashed = true);

    // Phase 2: flash fade out
    await _flashController.reverse();
    if (!mounted) return;

    // Phase 3: reveal
    _revealController.forward();
  }

  @override
  void dispose() {
    _runeRingController.dispose();
    _flashController.dispose();
    _revealController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEvolution = widget.event.isStageEvolution;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark
        ? GameTheme.darkTextPrimary
        : GameTheme.lightTextPrimary;
    final surfaceColor = isDark
        ? GameTheme.darkSurfaceCard
        : GameTheme.lightSurfaceCard;
    final borderColor = isDark
        ? GameTheme.darkSurfaceBorder
        : GameTheme.lightSurfaceBorder;
    final accentColor = isEvolution ? GameTheme.accentGold : GameTheme.primary;

    return Center(
      child: Material(
        color: Colors.transparent,
        child: Container(
          width: 324,
          margin: const EdgeInsets.symmetric(horizontal: 24),
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
          decoration: BoxDecoration(
            color: surfaceColor,
            borderRadius: BorderRadius.circular(16),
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
                  isEvolution ? 'STAGE EVOLUTION' : 'LEVEL UP',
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

              // Ritual Circle Arena
              SizedBox(
                width: 180,
                height: 180,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Concentric geometric ritual ring
                    AnimatedBuilder(
                      animation: _runeRingController,
                      builder: (context, child) {
                        return CustomPaint(
                          size: const Size(180, 180),
                          painter: _RuneRingPainter(
                            rotation: _runeRingController.value * 2 * math.pi,
                            color: accentColor.withValues(alpha: 0.28),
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

                    // Luminous flash overlay
                    if (isEvolution)
                      AnimatedBuilder(
                        animation: _flashAnim,
                        builder: (context, child) {
                          return Opacity(
                            opacity: _flashAnim.value,
                            child: Container(
                              width: 180,
                              height: 180,
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                              ),
                            ),
                          );
                        },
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
                  color: isDark
                      ? GameTheme.darkSurface
                      : GameTheme.lightBackground,
                  borderRadius: BorderRadius.circular(10),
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
                height: 44,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accentColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    elevation: 0,
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text(
                    'CLAIM REWARD',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
              ),
            ],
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

/// A focused, geometric summon ritual ring with subtle tick marks and concentric circles
class _RuneRingPainter extends CustomPainter {
  final double rotation;
  final Color color;

  _RuneRingPainter({required this.rotation, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerRadius = size.width / 2 - 4;
    final innerRadius = outerRadius - 14;

    final ringPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    final subtleRingPaint = Paint()
      ..color = color.withValues(alpha: 0.4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;

    // Draw concentric rings
    canvas.drawCircle(center, outerRadius, ringPaint);
    canvas.drawCircle(center, innerRadius, subtleRingPaint);
    canvas.drawCircle(center, outerRadius - 28, subtleRingPaint);

    // Draw rotating geometric ticks
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(rotation);

    const tickCount = 16;
    const angleStep = (2 * math.pi) / tickCount;
    final tickPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    for (int i = 0; i < tickCount; i++) {
      final angle = i * angleStep;
      final isMajor = i % 4 == 0;
      final startR = innerRadius;
      final endR = isMajor ? outerRadius : outerRadius - 4;

      canvas.drawLine(
        Offset(startR * math.cos(angle), startR * math.sin(angle)),
        Offset(endR * math.cos(angle), endR * math.sin(angle)),
        tickPaint,
      );
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _RuneRingPainter oldDelegate) {
    return oldDelegate.rotation != rotation || oldDelegate.color != color;
  }
}
