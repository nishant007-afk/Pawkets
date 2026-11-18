import 'package:flutter/material.dart';

import '../../core/theme/game_theme.dart';

class AvatarPresetOption {
  final String id;
  final String label;
  final IconData icon;
  final Color lightFg;
  final Color lightBg;
  final Color darkFg;
  final Color darkBg;

  const AvatarPresetOption({
    required this.id,
    required this.label,
    required this.icon,
    required this.lightFg,
    required this.lightBg,
    required this.darkFg,
    required this.darkBg,
  });
}

class UserAvatarBadge extends StatelessWidget {
  final String presetId;
  final double size;
  final String? fallbackInitial;

  const UserAvatarBadge({
    super.key,
    required this.presetId,
    this.size = 48,
    this.fallbackInitial,
  });

  static const List<AvatarPresetOption> presets = [
    AvatarPresetOption(
      id: 'leaf',
      label: 'Botanical',
      icon: Icons.eco_rounded,
      lightFg: Color(0xFF3E6B4B),
      lightBg: Color(0xFFE4EFE7),
      darkFg: Color(0xFF84BA94),
      darkBg: Color(0xFF1D2C22),
    ),
    AvatarPresetOption(
      id: 'mountain',
      label: 'Peak',
      icon: Icons.terrain_rounded,
      lightFg: Color(0xFF3E5C66),
      lightBg: Color(0xFFE3ECEF),
      darkFg: Color(0xFF82AEBC),
      darkBg: Color(0xFF1B272B),
    ),
    AvatarPresetOption(
      id: 'moon',
      label: 'Nightfall',
      icon: Icons.nightlight_round,
      lightFg: Color(0xFF5356A8),
      lightBg: Color(0xFFE9EAFA),
      darkFg: Color(0xFF9EA2F0),
      darkBg: Color(0xFF212238),
    ),
    AvatarPresetOption(
      id: 'sun',
      label: 'Daybreak',
      icon: Icons.wb_sunny_rounded,
      lightFg: Color(0xFF9A6B16),
      lightBg: Color(0xFFF6EED9),
      darkFg: Color(0xFFE5BA5C),
      darkBg: Color(0xFF2E2718),
    ),
    AvatarPresetOption(
      id: 'wave',
      label: 'Tide',
      icon: Icons.waves_rounded,
      lightFg: Color(0xFF2B6B84),
      lightBg: Color(0xFFE1EFF4),
      darkFg: Color(0xFF76B7CE),
      darkBg: Color(0xFF192930),
    ),
    AvatarPresetOption(
      id: 'spark',
      label: 'Aurora',
      icon: Icons.auto_awesome_rounded,
      lightFg: Color(0xFF6B4E8E),
      lightBg: Color(0xFFECE6F5),
      darkFg: Color(0xFFB394DC),
      darkBg: Color(0xFF261F31),
    ),
  ];

  static const List<AvatarPresetOption> premiumPresets = [
    AvatarPresetOption(
      id: 'lotus',
      label: 'Golden Lotus',
      icon: Icons.spa_rounded,
      lightFg: Color(0xFF9A6B16),
      lightBg: Color(0xFFFBF1DA),
      darkFg: Color(0xFFE8BE60),
      darkBg: Color(0xFF322916),
    ),
    AvatarPresetOption(
      id: 'starlight',
      label: 'Starlight',
      icon: Icons.star_rounded,
      lightFg: Color(0xFF47509B),
      lightBg: Color(0xFFE6E8F8),
      darkFg: Color(0xFFA2A9F2),
      darkBg: Color(0xFF1E2036),
    ),
    AvatarPresetOption(
      id: 'crown',
      label: 'Forest Crown',
      icon: Icons.workspace_premium_rounded,
      lightFg: Color(0xFF346241),
      lightBg: Color(0xFFE0EDE4),
      darkFg: Color(0xFF83C296),
      darkBg: Color(0xFF1B2B20),
    ),
    AvatarPresetOption(
      id: 'solstice',
      label: 'Winter Solstice',
      icon: Icons.ac_unit_rounded,
      lightFg: Color(0xFF2B6B84),
      lightBg: Color(0xFFE2F1F7),
      darkFg: Color(0xFF86C5DC),
      darkBg: Color(0xFF192931),
    ),
    AvatarPresetOption(
      id: 'ember',
      label: 'Festive Ember',
      icon: Icons.local_fire_department_rounded,
      lightFg: Color(0xFFA84242),
      lightBg: Color(0xFFF8E6E6),
      darkFg: Color(0xFFE68585),
      darkBg: Color(0xFF321E1E),
    ),
    AvatarPresetOption(
      id: 'zen',
      label: 'Zen Bonsai',
      icon: Icons.forest_rounded,
      lightFg: Color(0xFF2C5E3B),
      lightBg: Color(0xFFE2EFE5),
      darkFg: Color(0xFF7CB88B),
      darkBg: Color(0xFF16251A),
    ),
    AvatarPresetOption(
      id: 'aurora',
      label: 'Northern Lights',
      icon: Icons.flare_rounded,
      lightFg: Color(0xFF2E6B80),
      lightBg: Color(0xFFE0EFF5),
      darkFg: Color(0xFF72B8D2),
      darkBg: Color(0xFF16272E),
    ),
  ];

  static const List<AvatarPresetOption> allPresets = [
    ...presets,
    ...premiumPresets,
  ];

  static AvatarPresetOption? findPreset(String id) {
    final normalized = switch (id) {
      'emerald' => 'leaf',
      'ocean' => 'wave',
      'violet' => 'spark',
      'amber' => 'sun',
      _ => id,
    };
    for (final p in allPresets) {
      if (p.id == normalized) return p;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final option = findPreset(presetId) ?? presets.first;

    if (findPreset(presetId) == null &&
        fallbackInitial != null &&
        fallbackInitial!.trim().isNotEmpty &&
        presetId != 'panda' &&
        presetId != 'fox' &&
        presetId != 'snow' &&
        presetId != 'leopard' &&
        presetId != 'bear') {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: GameTheme.primarySurfaceOf(isDark),
          shape: BoxShape.circle,
          border: Border.all(
            color: GameTheme.primaryOf(isDark).withValues(alpha: 0.4),
            width: 1.5,
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          fallbackInitial!.trim()[0].toUpperCase(),
          style: TextStyle(
            fontFamily: GameTextStyles.displayFamily,
            fontSize: size * 0.42,
            fontWeight: FontWeight.w700,
            color: GameTheme.primaryOf(isDark),
          ),
        ),
      );
    }

    final fg = isDark ? option.darkFg : option.lightFg;
    final bg = isDark ? option.darkBg : option.lightBg;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
        border: Border.all(
          color: fg.withValues(alpha: 0.35),
          width: 1.5,
        ),
      ),
      alignment: Alignment.center,
      child: Icon(
        option.icon,
        color: fg,
        size: size * 0.50,
      ),
    );
  }
}
