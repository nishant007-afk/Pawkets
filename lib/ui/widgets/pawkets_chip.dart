import 'package:flutter/material.dart';

import '../../core/theme/game_theme.dart';

/// The single pill used for filters and segments across the app.
enum PawketsChipTone {
  /// Filled with the primary color - the strongest selection.
  solid,

  /// Tinted primary - a lighter selection used by segment filters.
  soft,

  /// Quiet raised surface for unselected options.
  neutral,
}

class PawketsChip extends StatelessWidget {
  const PawketsChip({
    super.key,
    required this.label,
    this.tone = PawketsChipTone.neutral,
    this.dotColor,
    this.onTap,
    this.padding = const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
    this.fontSize = 12,
  });

  final String label;
  final PawketsChipTone tone;
  final Color? dotColor;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = GameTheme.primaryOf(isDark);
    final onPrimary = GameTheme.onPrimaryOf(isDark);
    final textMuted = GameTheme.textMutedOf(isDark);

    final (Color fill, Color text, Color? border, Color? dot) = switch (tone) {
      PawketsChipTone.solid => (
        primary,
        onPrimary,
        primary,
        dotColor == null ? null : onPrimary,
      ),
      PawketsChipTone.soft => (
        primary.withValues(alpha: isDark ? 0.22 : 0.14),
        primary,
        primary.withValues(alpha: 0.45),
        dotColor,
      ),
      PawketsChipTone.neutral => (
        GameTheme.surfaceElevatedOf(isDark),
        textMuted,
        null,
        dotColor,
      ),
    };

    return Semantics(
      button: onTap != null,
      selected: tone != PawketsChipTone.neutral,
      label: label,
      child: GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        padding: padding,
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(GameRadius.pill),
          border: border == null ? null : Border.all(color: border, width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (dot != null) ...[
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                fontFamily: GameTextStyles.bodyFamily,
                fontSize: fontSize,
                fontWeight: tone == PawketsChipTone.neutral
                    ? FontWeight.w500
                    : FontWeight.w700,
                color: text,
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }
}
