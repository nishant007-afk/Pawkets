import 'package:flutter/material.dart';

import '../../core/theme/game_theme.dart';
import '../../services/feedback_service.dart';
import 'pawkets_icons.dart';

/// A single bottom-navigation destination supporting custom cute icons or Material icons.
class PawketsNavItem {
  const PawketsNavItem({
    this.icon,
    this.activeIcon,
    this.customType,
    required this.label,
    this.badge,
  });

  final IconData? icon;
  final IconData? activeIcon;
  final PawketsIconType? customType;
  final String label;
  final int? badge;
}

/// Modern floating-dock bottom navigation bar with active pill indicator & spring bounce.
class PawketsNavBar extends StatelessWidget {
  const PawketsNavBar({
    super.key,
    required this.index,
    required this.items,
    required this.onTap,
    this.centerAction,
  });

  final int index;
  final List<PawketsNavItem> items;
  final ValueChanged<int> onTap;
  final Widget? centerAction;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final navBg = isDark ? const Color(0xFF171E1A) : Colors.white;
    final navBorder = isDark
        ? GameTheme.darkSurfaceBorder
        : GameTheme.surfaceBorder;
    final activeColor = isDark ? GameTheme.primaryLight : GameTheme.primary;
    final inactiveColor = isDark
        ? GameTheme.darkTextMuted
        : GameTheme.lightTextMuted;
    final pillBg = isDark
        ? GameTheme.primaryLight.withValues(alpha: 0.18)
        : GameTheme.primary.withValues(alpha: 0.12);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    Widget destination(int i) {
      final item = items[i];
      final selected = index == i;
      final iconColor = selected ? activeColor : inactiveColor;

      Widget iconWidget;
      if (item.customType != null) {
        iconWidget = PawketsIcon(
          type: item.customType!,
          size: 22,
          color: iconColor,
          filled: selected,
        );
      } else {
        iconWidget = Icon(
          selected ? (item.activeIcon ?? item.icon) : item.icon,
          size: 22,
          color: iconColor,
        );
      }

      return Expanded(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            FeedbackService.lightTap();
            onTap(i);
          },
          child: Semantics(
            button: true,
            selected: selected,
            label: item.label,
            child: Center(
              child: AnimatedScale(
                scale: selected ? 1.05 : 1.0,
                duration: reduceMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 180),
                curve: Curves.easeOutBack,
                child: AnimatedContainer(
                  duration: reduceMotion
                      ? Duration.zero
                      : const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  padding: EdgeInsets.symmetric(
                    horizontal: selected ? 14 : 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: selected ? pillBg : Colors.transparent,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.center,
                    children: [
                      iconWidget,
                      if (item.badge != null && item.badge! > 0)
                        Positioned(
                          top: -5,
                          right: -9,
                          child: Container(
                            constraints: const BoxConstraints(
                              minWidth: 16,
                              minHeight: 16,
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            decoration: BoxDecoration(
                              color: GameTheme.accentRuby,
                              borderRadius: BorderRadius.circular(
                                GameRadius.sm,
                              ),
                              border: Border.all(color: navBg, width: 1.5),
                            ),
                            child: Center(
                              child: Text(
                                item.badge! > 99 ? '99+' : '${item.badge}',
                                style: const TextStyle(
                                  fontFamily: GameTextStyles.bodyFamily,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                  height: 1.1,
                                ),
                              ),
                            ),
                          ),
                        ),
                      if (item.badge != null && item.badge == 0)
                        Positioned(
                          top: -2,
                          right: -3,
                          child: Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: GameTheme.accent,
                              shape: BoxShape.circle,
                              border: Border.all(color: navBg, width: 1.5),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
        child: Container(
          height: 58,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.32 : 0.06),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          // No BackdropFilter: a sigma-18 blur over scrolling content
          // re-blurs everything beneath the dock on every frame. The
          // near-solid fill keeps the same frosted look at a fraction
          // of the cost on low-end devices.
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              decoration: BoxDecoration(
                color: navBg.withValues(alpha: isDark ? 0.92 : 0.97),
                borderRadius: BorderRadius.circular(28),
                border: Border.all(
                  color: navBorder.withValues(alpha: isDark ? 0.85 : 0.9),
                  width: 1.0,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: List.generate(items.length, destination),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
