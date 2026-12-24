import 'package:flutter/material.dart';

/// A minimal shimmer skeleton block for loading states.
/// Uses a subtle pulse animation on a warm neutral background.
class ShimmerSkeleton extends StatefulWidget {
  final double width;
  final double height;
  final double borderRadius;

  const ShimmerSkeleton({
    super.key,
    this.width = double.infinity,
    this.height = 16,
    this.borderRadius = 8,
  });

  @override
  State<ShimmerSkeleton> createState() => _ShimmerSkeletonState();
}

class _ShimmerSkeletonState extends State<ShimmerSkeleton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion) {
      _controller.stop();
      _controller.value = 0.5;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseColor = isDark
        ? Colors.white.withValues(alpha: 0.06)
        : Colors.black.withValues(alpha: 0.04);
    final shimmerColor = isDark
        ? Colors.white.withValues(alpha: 0.12)
        : Colors.black.withValues(alpha: 0.08);

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = _controller.value;
        final opacity = (t < 0.5) ? t * 2 : (1 - t) * 2;
        final color = Color.lerp(baseColor, shimmerColor, opacity)!;

        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(widget.borderRadius),
          ),
        );
      },
    );
  }
}

/// Dashboard skeleton: pet area + habit list placeholder.
class DashboardSkeleton extends StatelessWidget {
  const DashboardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          const SizedBox(height: 60),
          // Pet circle placeholder
          const ShimmerSkeleton(width: 160, height: 160, borderRadius: 80),
          const SizedBox(height: 16),
          // Name placeholder
          const ShimmerSkeleton(width: 120, height: 18, borderRadius: 9),
          const SizedBox(height: 8),
          // Level placeholder
          const ShimmerSkeleton(width: 80, height: 14, borderRadius: 7),
          const SizedBox(height: 32),
          // Habit list placeholders
          ...List.generate(
            4,
            (i) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  const ShimmerSkeleton(
                    width: 22,
                    height: 22,
                    borderRadius: 11,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ShimmerSkeleton(
                          width: 140 + i * 20.0,
                          height: 14,
                          borderRadius: 7,
                        ),
                        const SizedBox(height: 6),
                        ShimmerSkeleton(width: 80, height: 11, borderRadius: 5),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Habits screen skeleton: header + habit list placeholder.
class HabitsSkeleton extends StatelessWidget {
  const HabitsSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [
          const SizedBox(height: 80),
          // Frequency tabs placeholder
          Row(
            children: List.generate(
              3,
              (i) => Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ShimmerSkeleton(
                  width: 70 + i * 10.0,
                  height: 32,
                  borderRadius: 16,
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          // Habit list placeholders
          ...List.generate(
            5,
            (i) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  const ShimmerSkeleton(
                    width: 22,
                    height: 22,
                    borderRadius: 11,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ShimmerSkeleton(
                          width: 160 - i * 15.0,
                          height: 14,
                          borderRadius: 7,
                        ),
                        const SizedBox(height: 6),
                        ShimmerSkeleton(width: 90, height: 11, borderRadius: 5),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Leaderboard skeleton: header + podium + list placeholder.
class LeaderboardSkeleton extends StatelessWidget {
  const LeaderboardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      // Scrollable so the fixed-height placeholders never overflow on
      // short viewports (landscape, split-screen) — and so the
      // RefreshIndicator wrapping this skeleton has a scrollable to
      // drive during load.
      child: SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 80),
            // Title placeholder
            const ShimmerSkeleton(width: 200, height: 22, borderRadius: 11),
            const SizedBox(height: 24),
            // Podium placeholders — scaled down on narrow phones so the
            // fixed 274px row can't overflow a 320px screen.
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const ShimmerSkeleton(
                    width: 80,
                    height: 80,
                    borderRadius: 12,
                  ),
                  const SizedBox(width: 12),
                  const ShimmerSkeleton(
                    width: 90,
                    height: 100,
                    borderRadius: 12,
                  ),
                  const SizedBox(width: 12),
                  const ShimmerSkeleton(
                    width: 80,
                    height: 70,
                    borderRadius: 12,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            // List placeholders
            ...List.generate(
              5,
              (i) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    const ShimmerSkeleton(
                      width: 24,
                      height: 14,
                      borderRadius: 7,
                    ),
                    const SizedBox(width: 12),
                    const ShimmerSkeleton(
                      width: 36,
                      height: 36,
                      borderRadius: 18,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ShimmerSkeleton(
                            width: 120 + i * 10.0,
                            height: 14,
                            borderRadius: 7,
                          ),
                          const SizedBox(height: 6),
                          const ShimmerSkeleton(
                            width: 60,
                            height: 11,
                            borderRadius: 5,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
