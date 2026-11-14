import 'package:flutter/material.dart';

import '../../core/theme/game_theme.dart';

/// Returns a two-stop color list for the radial ambient glow behind the pet.
///
/// Dawn  (05:00–08:00): soft rose-gold & mist amber
/// Midday (08:00–17:00): warm sunlit emerald tint
/// Dusk  (17:00–21:00): deep dusk indigo & lilac rim
/// Night (21:00–05:00): obsidian slate & starlight
List<Color> circadianColors() {
  final hour = DateTime.now().hour;
  if (hour >= 5 && hour < 8) {
    // Dawn – soft rose-gold inner, mist amber outer
    return [
      GameTheme.accentGoldLight.withValues(alpha: 0.35),
      const Color(0x50E8B4B8),
    ];
  } else if (hour >= 8 && hour < 17) {
    // Midday – warm sunlit emerald inner, pale gold outer
    return [
      GameTheme.primaryLight.withValues(alpha: 0.28),
      GameTheme.accentGold.withValues(alpha: 0.22),
    ];
  } else if (hour >= 17 && hour < 21) {
    // Dusk – deep dusk indigo inner, lilac rim
    return [const Color(0x454A5B8B), const Color(0x407E6B9E)];
  } else {
    // Midnight – obsidian slate inner, starlight outer
    return [
      const Color(0x301A1612),
      GameTheme.accentCyan.withValues(alpha: 0.18),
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
          gradient: RadialGradient(colors: colors, stops: const [0.3, 1.0]),
        ),
      ),
    );
  }
}
