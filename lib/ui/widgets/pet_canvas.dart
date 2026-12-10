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
  final bool showAmbientGlow;
  final double dailyCompletionRate;

  const PetCanvas({
    super.key,
    required this.pet,
    this.size = 200,
    this.isFeeding = false,
    this.isEvolving = false,
    this.showAmbientGlow = true,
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

  bool _reduceMotion = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.of(context).disableAnimations;
    if (reduce == _reduceMotion) return;
    _reduceMotion = reduce;
    // Reduced-motion previously only zeroed the animation *values* while
    // the controller kept rebuilding the whole Stack at 60fps.
    if (reduce) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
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
    if (mood >= 0.9) return 2600;
    if (mood >= 0.4) return 2200;
    return 3400;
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
    final count = 7 + rng.nextInt(4);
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

              final breathAmplitude = mood >= 0.9
                  ? 4.0
                  : mood >= 0.4
                  ? 3.5
                  : 2.5;
              final breath = reducedMotion
                  ? 0.0
                  : math.sin(_controller.value * 2 * math.pi) * breathAmplitude;

              final drowsyTilt = (!reducedMotion && mood < 0.4)
                  ? math.sin(_controller.value * math.pi) * 0.025
                  : 0.0;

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

              final squishVal = math.sin(_petTapController.value * math.pi);
              final scaleX = reducedMotion ? 1.0 : (1.0 + squishVal * 0.11);
              final scaleY = reducedMotion ? 1.0 : (1.0 - squishVal * 0.08);

              return Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  if (widget.showAmbientGlow)
                    PetAmbientBackground(colors: circadian),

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
                            accessoryId: widget.pet.equippedAccessoryId,
                            accentColorValue: widget.pet.accentColorValue,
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
