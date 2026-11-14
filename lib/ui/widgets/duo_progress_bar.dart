import 'package:flutter/material.dart';

import '../../core/theme/game_theme.dart';

/// A vibrant, animated progress bar inspired by Duolingo's tactile design.
///
/// Features:
/// - Smooth spring animation when progress changes
/// - Glossy specular highlight along the top edge
/// - 3D depth rim at the bottom
/// - Crisp contrast in both dark and light modes
class DuoProgressBar extends StatelessWidget {
  final double value; // 0.0 to 1.0
  final double height;
  final Color? fillColor;
  final List<Color>? gradientColors;
  final Color? trackColor;
  final Duration duration;

  const DuoProgressBar({
    super.key,
    required this.value,
    this.height = 10.0,
    this.fillColor,
    this.gradientColors,
    this.trackColor,
    this.duration = const Duration(milliseconds: 450),
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final clampedValue = value.clamp(0.0, 1.0);

    final bgTrack = trackColor ??
        (isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0));

    final defaultGrad = gradientColors ??
        (isDark
            ? [const Color(0xFF34D399), const Color(0xFF10B981)]
            : [const Color(0xFF10B981), const Color(0xFF059669)]);

    return Container(
      height: height,
      decoration: BoxDecoration(
        color: bgTrack,
        borderRadius: BorderRadius.circular(height / 2),
        border: Border.all(
          color: isDark ? Colors.black.withValues(alpha: 0.3) : const Color(0xFFCBD5E1),
          width: 0.8,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Animated Fill Bar
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0.0, end: clampedValue),
            duration: duration,
            curve: Curves.easeOutCubic,
            builder: (context, animatedVal, _) {
              if (animatedVal <= 0.001) return const SizedBox.shrink();
              return FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: animatedVal,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: defaultGrad,
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                    borderRadius: BorderRadius.circular(height / 2),
                    boxShadow: [
                      BoxShadow(
                        color: defaultGrad.first.withValues(alpha: 0.3),
                        blurRadius: 4,
                        offset: const Offset(0, 1),
                      ),
                    ],
                  ),
                  child: Stack(
                    children: [
                      // Top highlight gloss line (Duolingo signature shine)
                      Positioned(
                        top: 1,
                        left: 2,
                        right: 2,
                        height: (height / 2) - 1,
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.35),
                            borderRadius: BorderRadius.circular((height / 2)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
