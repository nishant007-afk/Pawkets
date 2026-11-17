import 'package:flutter/material.dart';

import '../../core/theme/game_theme.dart';
import '../../services/feedback_service.dart';

/// A single bottom-navigation destination with real Material icons.
class PawketsNavItem {
  const PawketsNavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    this.badge,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final int? badge;
}

/// Themed modern bottom navigation bar.
///
/// Features clean elevated surfaces, animated indicator pill on active selection,
/// tactile feedback, and flawless dark/light mode contrast.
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
    final navBg = isDark ? GameTheme.darkSurface : GameTheme.surface;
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

    Widget destination(int i) {
      final item = items[i];
      final selected = index == i;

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
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(GameRadius.lg),
                splashColor: Colors.transparent,
                splashFactory: NoSplash.splashFactory,
                highlightColor: Colors.transparent,
                onTap: () {
                  FeedbackService.lightTap();
                  onTap(i);
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOutCubic,
                    padding: EdgeInsets.symmetric(
                      horizontal: selected ? 16 : 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: selected ? pillBg : Colors.transparent,
                      borderRadius: BorderRadius.circular(GameRadius.pill),
                    ),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        AnimatedScale(
                          scale: selected ? 1.08 : 1.0,
                          duration: const Duration(milliseconds: 180),
                          curve: Curves.easeOutBack,
                          child: Icon(
                            selected ? item.activeIcon : item.icon,
                            size: 22,
                            color: selected ? activeColor : inactiveColor,
                          ),
                        ),
                        if (item.badge != null && item.badge! > 0)
                          Positioned(
                            top: -4,
                            right: -8,
                            child: Container(
                              constraints: const BoxConstraints(
                                minWidth: 16,
                                minHeight: 16,
                              ),
                              padding: const EdgeInsets.symmetric(horizontal: 4),
                              decoration: BoxDecoration(
                                color: GameTheme.accentRuby,
                                borderRadius: BorderRadius.circular(GameRadius.sm),
                                border: Border.all(
                                  color: navBg,
                                  width: 1.5,
                                ),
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
                                border: Border.all(
                                  color: navBg,
                                  width: 1.5,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 2),
                  AnimatedDefaultTextStyle(
                    duration: const Duration(milliseconds: 180),
                    style: TextStyle(
                      fontFamily: GameTextStyles.bodyFamily,
                      fontSize: 11,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: selected ? activeColor : inactiveColor,
                      letterSpacing: 0.05,
                    ),
                    child: Text(item.label),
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

  final rowChildren = <Widget>[];
  for (var i = 0; i < items.length; i++) {
    rowChildren.add(destination(i));
  }

  return Material(
    color: navBg,
    child: Container(
      decoration: BoxDecoration(
        color: navBg,
        border: Border(
          top: BorderSide(
            color: navBorder,
            width: 1.0,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.04),
            blurRadius: 12,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: rowChildren,
          ),
        ),
      ),
    ),
  );
}
}
