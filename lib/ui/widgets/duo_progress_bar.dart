import 'package:flutter/material.dart';

/// A vibrant, animated progress bar inspired by Duolingo's tactile design.
///
/// Features:
/// - Smooth spring animation when progress changes
/// - Glossy specular highlight along the top edge
/// - 3D depth rim at the bottom
/// - Crisp contrast in both dark and light modes with Warm Woodland Tactile tones.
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
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    final bgTrack = trackColor ??
        (isDark ? const Color(0xFF202B25) : const Color(0xFFEFECE6));

    final defaultGrad = gradientColors ??
        (isDark
            ? [const Color(0xFF68B684), const Color(0xFF529E72)]
            : [const Color(0xFF529E72), const Color(0xFF2D6A4F)]);

    return Container(
      height: height,
      decoration: BoxDecoration(
        color: bgTrack,
        borderRadius: BorderRadius.circular(height / 2),
        border: Border.all(
          color: isDark ? const Color(0xFF28362F) : const Color(0xFFE2DDD3),
          width: 1.0,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Animated Fill Bar
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0.0, end: clampedValue),
            duration: reduceMotion ? Duration.zero : duration,
            curve: Curves.easeOutCubic,
            builder: (context, val, _) {
              if (val <= 0.0) return const SizedBox.shrink();
              return FractionallySizedBox(
                widthFactor: val,
                heightFactor: 1.0,
                alignment: Alignment.centerLeft,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: defaultGrad,
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                    borderRadius: BorderRadius.circular(height / 2),
                  ),
                  child: Stack(
                    children: [
                      // Specular top highlight (tactile 3D gloss)
                      Positioned(
                        top: 1,
                        left: 2,
                        right: 2,
                        height: height * 0.35,
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.28),
                            borderRadius: BorderRadius.circular(height * 0.25),
                          ),
                        ),
                      ),
                      // Bottom lip bevel
                      Positioned(
                        bottom: 0,
                        left: 0,
                        right: 0,
                        height: 1.5,
                        child: Container(
                          color: isDark
                              ? const Color(0xFF3B7A56)
                              : const Color(0xFF1B4332),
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
