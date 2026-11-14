import 'package:flutter/material.dart';

import '../../core/theme/game_theme.dart';

/// Themed bottom-sheet helper.
///
/// Resolves the sheet background from the active theme and keeps keyboard
/// avoidance.
Future<T?> showPawketsSheet<T>(
  BuildContext context, {
  String? title,
  required Widget child,
}) {
  FocusScope.of(context).unfocus();
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final background = isDark
      ? GameTheme.darkSurfaceCard
      : GameTheme.surfaceRaised;
  final textPrimary = isDark
      ? GameTheme.darkTextPrimary
      : GameTheme.lightTextPrimary;

  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.only(
        topLeft: Radius.circular(15),
        topRight: Radius.circular(15),
      ),
    ),
    builder: (sheetContext) => SingleChildScrollView(
      child: Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: title == null ? 8 : 4,
          bottom: MediaQuery.viewInsetsOf(sheetContext).bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (title != null) ...[
              Text(
                title,
                style: GameTextStyles.h4.copyWith(color: textPrimary),
              ),
              const SizedBox(height: 12),
            ],
            child,
          ],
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
