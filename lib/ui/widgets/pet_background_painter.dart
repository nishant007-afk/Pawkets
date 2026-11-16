import 'package:flutter/material.dart';

import '../../core/theme/game_theme.dart';

/// Returns a warm sanctuary two-stop color list for the radial ambient glow behind the pet.
///
/// Dawn  (05:00–08:00): soft apricot & honey mist
/// Midday (08:00–17:00): warm sunlit terracotta & oat glow
/// Dusk  (17:00–21:00): golden hour ember & warm clay
/// Night (21:00–05:00): soft starlit amber & warm cacao
List<Color> circadianColors() {
  final hour = DateTime.now().hour;
  if (hour >= 5 && hour < 8) {
    return [
      const Color(0xFFF5B041).withValues(alpha: 0.24),
      Colors.transparent,
    ];
  } else if (hour >= 8 && hour < 17) {
    return [
      GameTheme.primaryLight.withValues(alpha: 0.22),
      Colors.transparent,
    ];
  } else if (hour >= 17 && hour < 21) {
    return [
      const Color(0xFF73A983).withValues(alpha: 0.18),
      Colors.transparent,
    ];
  } else {
    return [
      const Color(0xFFF3A847).withValues(alpha: 0.18),
      Colors.transparent,
    ];
  }
}

class PetAmbientBackground extends StatelessWidget {
  final List<Color> colors;

  const PetAmbientBackground({super.key, required this.colors});

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: colors,
            stops: const [0.0, 0.85],
          ),
        ),
      ),
    );
  }
}
