import 'package:flutter/material.dart';

import '../../core/constants/game_constants.dart';
import '../../core/theme/game_theme.dart';
import '../../models/pet.dart';
import '../widgets/pet_canvas.dart';

enum ScreenPreviewType {
  companionHud,
  habitsPage,
  createHabit,
  ranksLeaderboard,
  profileSettings,
}

class ScreenPreviewMockup extends StatelessWidget {
  final ScreenPreviewType type;
  final bool isFullScreen;
  final double? width;
  final double? height;

  const ScreenPreviewMockup({
    super.key,
    required this.type,
    this.isFullScreen = false,
    this.width,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final frameBg = isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC);
    final innerBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final borderCol = isDark
        ? GameTheme.darkSurfaceBorder
        : GameTheme.lightSurfaceBorder;
    final textCol = isDark
        ? GameTheme.darkTextPrimary
        : GameTheme.lightTextPrimary;
    final textMuted = GameTheme.textMuted;

    final containerWidth = isFullScreen
        ? (width ?? double.infinity)
        : (width ?? 255.0);
    final containerHeight = isFullScreen
        ? (height ?? double.infinity)
        : (height ?? 240.0);
    final borderRadiusVal = isFullScreen ? 24.0 : 16.0;

    return Container(
      width: containerWidth,
      height: containerHeight,
      decoration: BoxDecoration(
        color: frameBg,
        borderRadius: BorderRadius.circular(borderRadiusVal),
        border: Border.all(
          color: isFullScreen
              ? (isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1))
              : borderCol,
          width: isFullScreen ? 2.0 : 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.12),
            blurRadius: isFullScreen ? 24 : 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadiusVal - 2),
        child: Column(
          children: [
            // Smartphone Notch / Status Bar
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: isFullScreen ? 16 : 12,
                vertical: isFullScreen ? 8 : 6,
              ),
              color: isDark ? const Color(0xFF090D16) : const Color(0xFFE2E8F0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Text(
                        isFullScreen ? '9:41' : '',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: textMuted,
                        ),
                      ),
                      if (!isFullScreen) ...[
                        Container(
                          width: 6,
                          height: 6,
                          decoration: const BoxDecoration(
                            color: GameTheme.accentEmerald,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          _getTitle(),
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                            color: textMuted,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (isFullScreen)
                    Container(
                      width: 64,
                      height: 14,
                      decoration: BoxDecoration(
                        color: isDark ? Colors.black : const Color(0xFF1E293B),
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  Row(
                    children: [
                      Icon(
                        Icons.signal_cellular_alt_rounded,
                        size: isFullScreen ? 12 : 10,
                        color: textMuted,
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.wifi_rounded,
                        size: isFullScreen ? 12 : 10,
                        color: textMuted,
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.battery_full_rounded,
                        size: isFullScreen ? 12 : 10,
                        color: textMuted,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: borderCol, thickness: 0.8),

            // Mockup content body
            Expanded(
              child: Padding(
                padding: EdgeInsets.all(isFullScreen ? 14 : 10),
                child: _buildBody(
                  innerBg,
                  borderCol,
                  textCol,
                  textMuted,
                  isDark,
                ),
              ),
            ),

            if (isFullScreen)
              // Smartphone Home Indicator Bar
              Padding(
                padding: const EdgeInsets.only(bottom: 6, top: 2),
                child: Center(
                  child: Container(
                    width: 72,
                    height: 3.5,
                    decoration: BoxDecoration(
                      color: textMuted.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _getTitle() {
    switch (type) {
      case ScreenPreviewType.companionHud:
        return 'HOME ARENA';
      case ScreenPreviewType.habitsPage:
        return 'DAILY QUESTS';
      case ScreenPreviewType.createHabit:
        return 'HABIT CRAFTING';
      case ScreenPreviewType.ranksLeaderboard:
        return 'LEADERBOARDS';
      case ScreenPreviewType.profileSettings:
        return 'PROFILE & SETTINGS';
    }
  }

  Widget _buildBody(
    Color innerBg,
    Color borderCol,
    Color textCol,
    Color textMuted,
    bool isDark,
  ) {
    switch (type) {
      case ScreenPreviewType.companionHud:
        final samplePet = Pet(
          id: 'preview_pet',
          name: 'Rinzo',
          species: PetSpecies.redPanda,
          level: 3,
          currentXp: 80,
          availableFoodXp: 45,
          happiness: 0.95,
          stage: 2,
        );
        return Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Rinzo : Hatchling',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: textCol,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        'Stage 2 of 5',
                        style: TextStyle(
                          fontSize: 8.5,
                          fontWeight: FontWeight.w600,
                          color: textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: GameTheme.primary.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text(
                    'LVL 3',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      color: GameTheme.primary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            // Procedural Canvas thumbnail
            SizedBox(
              height: 80,
              child: Center(child: PetCanvas(pet: samplePet, size: 78)),
            ),
            const SizedBox(height: 6),
            // Progress Bar
            _miniProgressBar(
              progress: 0.65,
              color: GameTheme.primary,
              trackColor: isDark
                  ? const Color(0xFF334155)
                  : const Color(0xFFE2E8F0),
            ),
            const SizedBox(height: 8),
            // Treat row with quick feeding buttons
            Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      const Icon(
                        Icons.cookie_rounded,
                        size: 12,
                        color: GameTheme.accentGold,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        '45 XP Bank',
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          color: textCol,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3.5,
                  ),
                  decoration: BoxDecoration(
                    color: isDark
                        ? GameTheme.accentGold
                        : const Color(0xFFD97706),
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: const Text(
                    'FEED +15 XP',
                    style: TextStyle(
                      fontSize: 8.5,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ],
        );

      case ScreenPreviewType.habitsPage:
        return Column(
          children: [
            // Mini filter tabs
            Row(
              children: [
                _miniTab('Today', true),
                const SizedBox(width: 4),
                _miniTab('Weekly', false),
                const SizedBox(width: 4),
                _miniTab('Monthly', false),
              ],
            ),
            const SizedBox(height: 6),
            // Mini habit 1 (active)
            _miniHabitRow(
              title: 'Drink 2L Water',
              cat: 'HEALTH',
              catColor: const Color(0xFF10B981),
              xp: 15,
              isDone: false,
              innerBg: innerBg,
              borderCol: borderCol,
              textCol: textCol,
            ),
            const SizedBox(height: 4),
            // Mini habit 2 (completed with strike)
            _miniHabitRow(
              title: '45m Deep Focus',
              cat: 'FOCUS',
              catColor: const Color(0xFF6366F1),
              xp: 25,
              isDone: true,
              innerBg: innerBg,
              borderCol: borderCol,
              textCol: textCol,
            ),
            const SizedBox(height: 4),
            // Mini habit 3 (active)
            _miniHabitRow(
              title: 'Evening Walk',
              cat: 'FITNESS',
              catColor: const Color(0xFFEF4444),
              xp: 15,
              isDone: false,
              innerBg: innerBg,
              borderCol: borderCol,
              textCol: textCol,
            ),
          ],
        );

      case ScreenPreviewType.createHabit:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Habit Name',
              style: TextStyle(
                fontSize: 8.5,
                fontWeight: FontWeight.w800,
                color: textMuted,
              ),
            ),
            const SizedBox(height: 2),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              decoration: BoxDecoration(
                color: innerBg,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: borderCol),
              ),
              child: Text(
                'Morning Meditation',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: textCol,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Category Chips',
              style: TextStyle(
                fontSize: 8.5,
                fontWeight: FontWeight.w800,
                color: textMuted,
              ),
            ),
            const SizedBox(height: 3),
            Row(
              children: [
                _miniChip('Health', true, const Color(0xFF10B981)),
                const SizedBox(width: 4),
                _miniChip('Mind', false, const Color(0xFF06B6D4)),
                const SizedBox(width: 4),
                _miniChip('+ Custom', false, GameTheme.primary),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Frequency & XP Reward',
              style: TextStyle(
                fontSize: 8.5,
                fontWeight: FontWeight.w800,
                color: textMuted,
              ),
            ),
            const SizedBox(height: 3),
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: GameTheme.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: const Text(
                      'Daily Routine',
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        color: GameTheme.primary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF59E0B).withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: const Text(
                    '+30 XP',
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFFD97706),
                    ),
                  ),
                ),
              ],
            ),
          ],
        );

      case ScreenPreviewType.ranksLeaderboard:
        return Column(
          children: [
            // Mini podium preview
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                _miniPodiumBar(
                  '#2',
                  'Elena',
                  '740 XP',
                  40,
                  const Color(0xFF94A3B8),
                  innerBg,
                  borderCol,
                  textCol,
                ),
                const SizedBox(width: 8),
                _miniPodiumBar(
                  '#1',
                  'Aarav',
                  '920 XP',
                  54,
                  GameTheme.accentGold,
                  innerBg,
                  borderCol,
                  textCol,
                ),
                const SizedBox(width: 8),
                _miniPodiumBar(
                  '#3',
                  'Sheru',
                  '580 XP',
                  32,
                  const Color(0xFFD97706),
                  innerBg,
                  borderCol,
                  textCol,
                ),
              ],
            ),
            const SizedBox(height: 8),
            // Mini list row (User highlighted)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              decoration: BoxDecoration(
                color: GameTheme.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: GameTheme.primary.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  const Text(
                    '#4',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      color: GameTheme.primary,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'You (Pathfinder)',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: textCol,
                      ),
                    ),
                  ),
                  const Text(
                    '420 XP',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: GameTheme.accentGold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );

      case ScreenPreviewType.profileSettings:
        return Column(
          children: [
            // User header
            Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: GameTheme.primary.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.person_rounded,
                    size: 18,
                    color: GameTheme.primary,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pathfinder Hero',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: textCol,
                        ),
                      ),
                      Text(
                        'Bronze Tier Explorer',
                        style: TextStyle(fontSize: 8.5, color: textMuted),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: GameTheme.accentGold.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text(
                    'PRO',
                    style: TextStyle(
                      fontSize: 8.5,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFFD97706),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            // Settings menu items Instagram style
            _miniSettingRow(
              icon: Icons.shield_rounded,
              label: 'Streak Shields: 3 Available',
              textCol: textCol,
              borderCol: borderCol,
              innerBg: innerBg,
            ),
            const SizedBox(height: 4),
            _miniSettingRow(
              icon: Icons.dark_mode_rounded,
              label: 'Appearance: Light / Dark',
              textCol: textCol,
              borderCol: borderCol,
              innerBg: innerBg,
            ),
            const SizedBox(height: 4),
            _miniSettingRow(
              icon: Icons.lock_outline_rounded,
              label: 'Privacy & Terms of Service',
              textCol: textCol,
              borderCol: borderCol,
              innerBg: innerBg,
            ),
          ],
        );
    }
  }

  Widget _miniChip(String label, bool selected, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
      decoration: BoxDecoration(
        color: selected ? color.withValues(alpha: 0.15) : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: selected ? color : GameTheme.textMuted.withValues(alpha: 0.4),
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 8.5,
          fontWeight: FontWeight.w700,
          color: selected ? color : GameTheme.textMuted,
        ),
      ),
    );
  }

  Widget _miniSettingRow({
    required IconData icon,
    required String label,
    required Color textCol,
    required Color borderCol,
    required Color innerBg,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: innerBg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: borderCol, width: 0.8),
      ),
      child: Row(
        children: [
          Icon(icon, size: 12, color: GameTheme.primary),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w600,
                color: textCol,
              ),
            ),
          ),
          const Icon(
            Icons.chevron_right_rounded,
            size: 12,
            color: GameTheme.textMuted,
          ),
        ],
      ),
    );
  }

  Widget _miniTab(String text, bool active) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 3),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? GameTheme.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
            color: active ? Colors.white : GameTheme.textMuted,
          ),
        ),
      ),
    );
  }

  Widget _miniHabitRow({
    required String title,
    required String cat,
    required Color catColor,
    required int xp,
    required bool isDone,
    required Color innerBg,
    required Color borderCol,
    required Color textCol,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: innerBg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: borderCol, width: 0.8),
      ),
      child: Row(
        children: [
          Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              color: isDone ? GameTheme.accentEmerald : Colors.transparent,
              borderRadius: BorderRadius.circular(3),
              border: Border.all(
                color: isDone ? GameTheme.accentEmerald : GameTheme.textMuted,
                width: 1.2,
              ),
            ),
            child: isDone
                ? const Icon(Icons.check_rounded, size: 10, color: Colors.white)
                : null,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: isDone ? GameTheme.textMuted : textCol,
                    decoration: isDone ? TextDecoration.lineThrough : null,
                  ),
                ),
                Text(
                  cat,
                  style: TextStyle(
                    fontSize: 7.5,
                    fontWeight: FontWeight.w800,
                    color: catColor,
                  ),
                ),
              ],
            ),
          ),
          Text(
            '+$xp XP',
            style: const TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w800,
              color: GameTheme.accentGold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _miniProgressBar({
    required double progress,
    required Color color,
    required Color trackColor,
  }) {
    return Container(
      height: 6,
      width: double.infinity,
      decoration: BoxDecoration(
        color: trackColor,
        borderRadius: BorderRadius.circular(3),
      ),
      child: FractionallySizedBox(
        alignment: Alignment.centerLeft,
        widthFactor: progress,
        child: Container(
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
      ),
    );
  }

  Widget _miniPodiumBar(
    String rank,
    String name,
    String xp,
    double height,
    Color crownColor,
    Color innerBg,
    Color borderCol,
    Color textCol,
  ) {
    return Column(
      children: [
        Text(
          name,
          style: TextStyle(
            fontSize: 8.5,
            fontWeight: FontWeight.w700,
            color: textCol,
          ),
        ),
        Text(
          xp,
          style: TextStyle(
            fontSize: 8,
            fontWeight: FontWeight.w800,
            color: crownColor,
          ),
        ),
        const SizedBox(height: 2),
        Container(
          width: 50,
          height: height,
          decoration: BoxDecoration(
            color: innerBg,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: crownColor, width: 1),
          ),
          child: Center(
            child: Text(
              rank,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w900,
                color: crownColor,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
