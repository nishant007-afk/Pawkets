import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../models/pet.dart';
import '../../core/theme/game_theme.dart';
import '../../services/feedback_service.dart';
import 'pet_painter.dart';
import 'pet_particles.dart';
import 'pet_background_painter.dart';
export 'pet_face_avatar.dart';

class PetCanvas extends StatefulWidget {
  final Pet pet;
  final double size;
  final bool isFeeding;
  final bool isEvolving;
  final double dailyCompletionRate;

  const PetCanvas({
    super.key,
    required this.pet,
    this.size = 200,
    this.isFeeding = false,
    this.isEvolving = false,
    this.dailyCompletionRate = 1.0,
  });

  @override
  State<PetCanvas> createState() => _PetCanvasState();
}

class _PetCanvasState extends State<PetCanvas> with TickerProviderStateMixin {
  late AnimationController _controller;
  late AnimationController _petTapController;
  late AnimationController _particleController;
  final List<PetParticle> _particles = [];
  int _tapCount = 0;

  @override
  void initState() {
    super.initState();
    final breathingMs = _moodBreathingDuration(widget.dailyCompletionRate);
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: breathingMs),
    )..repeat(reverse: true);

    _petTapController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );

    _particleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..addListener(_updateParticles);
  }

  @override
  void didUpdateWidget(PetCanvas oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((widget.isFeeding && !oldWidget.isFeeding) ||
        (widget.dailyCompletionRate > oldWidget.dailyCompletionRate)) {
      _handlePetTap();
    }
  }

  /// Breathing cycle duration in milliseconds, varies with pet mood.
  int _moodBreathingDuration(double mood) {
    if (mood >= 0.9) return 2800;
    if (mood >= 0.4) return 2200;
    return 3500;
  }

  @override
  void dispose() {
    _controller.dispose();
    _petTapController.dispose();
    _particleController.dispose();
    super.dispose();
  }

  void _handlePetTap() {
    FeedbackService.petTapped();
    _tapCount++;
    _petTapController.forward(from: 0.0);
    _emitParticles();
    _particleController.forward(from: 0.0);
  }

  void _emitParticles() {
    final rng = math.Random();
    final count = 7 + rng.nextInt(4); // 7–10 particles
    _particles.clear();
    _particles.addAll(
      PetParticle.emit(
        secondaryColor: widget.pet.species.secondaryColor,
        accentGold: GameTheme.accentGold,
        primary: GameTheme.primary,
        count: count,
      ),
    );
  }

  void _updateParticles() {
    for (final p in _particles) {
      p.update(0.016);
      p.alpha = (1.0 - _particleController.value).clamp(0.0, 1.0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final reducedMotion = MediaQuery.of(context).disableAnimations;
    final circadian = circadianColors();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return RepaintBoundary(
      child: Semantics(
        label:
            '${widget.pet.name}, a Level ${widget.pet.level} ${widget.pet.species.name} pet. Tap to pet.',
        button: true,
        child: GestureDetector(
          onTap: reducedMotion ? null : _handlePetTap,
          behavior: HitTestBehavior.opaque,
          child: AnimatedBuilder(
            animation: Listenable.merge([_controller, _petTapController]),
            builder: (context, child) {
              final mood = widget.dailyCompletionRate;

              // Breath amplitude varies with mood: gentle for happy,
              // steady for neutral, shallow for drowsy.
              final breathAmplitude = mood >= 0.9
                  ? 4.0
                  : mood >= 0.4
                  ? 3.5
                  : 2.5;
              final breath = reducedMotion
                  ? 0.0
                  : math.sin(_controller.value * 2 * math.pi) * breathAmplitude;

              // Drowsy pets get a slight head tilt applied on top of breathing.
              final drowsyTilt = (!reducedMotion && mood < 0.4)
                  ? math.sin(_controller.value * math.pi) * 0.025
                  : 0.0;

              // Happy pets get a gentle periodic bounce layered onto the tap bounce.
              final happyBounce =
                  (!reducedMotion && mood >= 0.9 && _controller.value > 0.92)
                  ? math.sin(_controller.value * math.pi) * 3.0
                  : 0.0;

              final blinkProgress = _controller.value;
              final isBlinking =
                  blinkProgress > 0.94 ||
                  (_petTapController.value > 0.15 &&
                      _petTapController.value < 0.45);
              final tapBounce = reducedMotion
                  ? 0.0
                  : math.sin(_petTapController.value * math.pi) * 12.0;

              // Organic squish-and-stretch on touch
              final squishVal = math.sin(_petTapController.value * math.pi);
              final scaleX = reducedMotion ? 1.0 : (1.0 + squishVal * 0.11);
              final scaleY = reducedMotion ? 1.0 : (1.0 - squishVal * 0.08);

              return Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  // Ambient circadian atmosphere
                  PetAmbientBackground(colors: circadian),

                  // ── Hero Pet Mood Ring (Living Paper Growth Halo) ──
                  CustomPaint(
                    size: Size(widget.size * 1.05, widget.size * 1.05),
                    painter: _PetMoodRingPainter(
                      progress: widget.dailyCompletionRate,
                      isDark: isDark,
                      animValue: _controller.value,
                    ),
                  ),

                  // ── Tactile Animated Pet Creature ──
                  Transform.translate(
                    offset: Offset(0, -tapBounce - happyBounce),
                    child: Transform.rotate(
                      angle: drowsyTilt,
                      child: Transform.scale(
                        scaleX: scaleX,
                        scaleY: scaleY,
                        alignment: Alignment.bottomCenter,
                        child: CustomPaint(
                          size: Size(widget.size, widget.size),
                          painter: PetPainter(
                            species: widget.pet.species,
                            stage: widget.pet.petStage,
                            xpProgress: widget.pet.progressToNextLevel,
                            breathOffset: breath,
                            animValue: _controller.value,
                            isBlinking: isBlinking,
                            isFeeding: widget.isFeeding,
                            isEvolving: widget.isEvolving,
                            mood: widget.dailyCompletionRate,
                          ),
                        ),
                      ),
                    ),
                  ),

                  // ── Particle Emitter Burst ──
                  if (_particleController.isAnimating)
                    Positioned.fill(
                      child: CustomPaint(
                        painter: PetParticlePainter(
                          particles: _particles,
                          centerX: widget.size / 2,
                          centerY: widget.size / 2,
                        ),
                      ),
                    ),

                  // ── Floating Affection Icon ──
                  if (_petTapController.isAnimating && !reducedMotion)
                    Positioned(
                      top: -14 - (_petTapController.value * 32),
                      child: Opacity(
                        opacity: (1.0 - _petTapController.value).clamp(
                          0.0,
                          1.0,
                        ),
                        child: Icon(
                          _tapCount.isEven
                              ? Icons.favorite_rounded
                              : Icons.auto_awesome_rounded,
                          color: _tapCount.isEven
                              ? GameTheme.accentHeart
                              : widget.pet.species.secondaryColor,
                          size: 24,
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Paints the Living Paper Mood Ring around the pet.
/// Shifts organically from Coral Ruby (0-35%) -> Honey Gold (35-75%) -> Emerald Mint (75-100%).
class _PetMoodRingPainter extends CustomPainter {
  final double progress;
  final bool isDark;
  final double animValue;

  const _PetMoodRingPainter({
    required this.progress,
    required this.isDark,
    required this.animValue,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.46;
    const strokeWidth = 3.0;

    // 1. Subtle Paper Track
    final trackPaint = Paint()
      ..color = (isDark ? Colors.white : const Color(0xFF0F172A)).withValues(
        alpha: isDark ? 0.08 : 0.06,
      )
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    canvas.drawCircle(center, radius, trackPaint);

    if (progress <= 0.0) return;

    // 2. Resolve Mood Ring Color Palette
    final clampedProgress = progress.clamp(0.0, 1.0);
    Color ringColor;
    if (clampedProgress < 0.35) {
      ringColor = GameTheme.accentRuby; // Restful Coral Ruby
    } else if (clampedProgress < 0.75) {
      ringColor = GameTheme.accentGold; // Warm Honey Gold
    } else {
      ringColor = GameTheme.primary; // Flourishing Emerald Mint
    }

    // 3. Ethereal Aura at 100%
    if (clampedProgress >= 1.0) {
      final pulseAlpha = (0.20 + math.sin(animValue * math.pi) * 0.12).clamp(
        0.0,
        1.0,
      );
      final auraPaint = Paint()
        ..color = GameTheme.primary.withValues(alpha: pulseAlpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6.0
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.0);
      canvas.drawCircle(center, radius, auraPaint);
    }

    // 4. Swept Progress Arc
    final sweepAngle = clampedProgress * 2 * math.pi;
    final arcPaint = Paint()
      ..color = ringColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      sweepAngle,
      false,
      arcPaint,
    );

    // 5. Living Leaf Tip Node
    final tipAngle = -math.pi / 2 + sweepAngle;
    final tipX = center.dx + radius * math.cos(tipAngle);
    final tipY = center.dy + radius * math.sin(tipAngle);

    final tipDotPaint = Paint()
      ..color = ringColor
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(tipX, tipY), strokeWidth + 1.2, tipDotPaint);

    final centerDotPaint = Paint()
      ..color = isDark ? const Color(0xFF1E293B) : Colors.white
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(tipX, tipY), 1.6, centerDotPaint);
  }

  @override
  bool shouldRepaint(covariant _PetMoodRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.isDark != isDark ||
        oldDelegate.animValue != animValue;
  }
}
