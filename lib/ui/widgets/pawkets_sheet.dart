import 'package:flutter/material.dart';

import '../../core/theme/game_theme.dart';

/// Themed bottom-sheet helper.
///
/// Features a top grab pill, top-right close cross, keyboard avoidance,
/// and theme contrast for dark and light modes.
Future<T?> showPawketsSheet<T>(
  BuildContext context, {
  String? title,
  required Widget child,
}) {
  FocusScope.of(context).unfocus();
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final background = isDark ? GameTheme.darkSurfaceCard : Colors.white;
  final textPrimary = isDark
      ? GameTheme.darkTextPrimary
      : GameTheme.lightTextPrimary;
  final textSecondary = isDark
      ? GameTheme.darkTextSecondary
      : GameTheme.lightTextSecondary;

  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    showDragHandle: false,
    backgroundColor: background,
    sheetAnimationStyle: AnimationStyle(
      duration: const Duration(milliseconds: 300),
      reverseDuration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    ),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(GameRadius.xl)),
    ),
    builder: (sheetContext) => RepaintBoundary(
      child: SafeArea(
        top: true,
        bottom: false,
        child: SingleChildScrollView(
          child: Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 18,
              bottom: MediaQuery.viewInsetsOf(sheetContext).bottom + 20,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: (isDark ? Colors.white : Colors.black).withValues(
                        alpha: 0.15,
                      ),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                if (title != null) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: GameTextStyles.displayFamily,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: textPrimary,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded, size: 20),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 48,
                          minHeight: 48,
                        ),
                        tooltip: 'Close',
                        color: textSecondary,
                        onPressed: () => Navigator.pop(sheetContext),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
                child,
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// Themed hairline divider using the active theme border token.
class PawketsDivider extends StatelessWidget {
  const PawketsDivider({super.key, this.height = 1});

  final double height;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Divider(
      height: height,
      thickness: 0.8,
      color: isDark
          ? GameTheme.darkSurfaceBorderSubtle
          : GameTheme.surfaceBorder,
    );
  }
}
