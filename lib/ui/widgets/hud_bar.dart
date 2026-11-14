import 'package:flutter/material.dart';

import '../../core/theme/game_theme.dart';

class HudBar extends StatelessWidget {
  final String label;
  final String currentText;
  final double progress;
  final Color fillColor;
  final IconData? icon;

  const HudBar({
    super.key,
    required this.label,
    required this.currentText,
    required this.progress,
    required this.fillColor,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final clampedProgress = progress.clamp(0.0, 1.0);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final trackColor = isDark
        ? GameTheme.darkSurface
        : GameTheme.lightSurfaceBorderSubtle;
    final borderColor = isDark
        ? GameTheme.darkSurfaceBorder
        : GameTheme.lightSurfaceBorder;
    final textLabelColor = isDark
        ? GameTheme.darkTextSecondary
        : GameTheme.lightTextSecondary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 14, color: fillColor),
                  const SizedBox(width: 6),
                ],
                Text(
                  label.toUpperCase(),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                    color: textLabelColor,
                  ),
                ),
              ],
            ),
            Text(
              currentText,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: fillColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Container(
          height: 10,
          decoration: BoxDecoration(
            color: trackColor,
            borderRadius: BorderRadius.circular(5),
            border: Border.all(color: borderColor, width: 1.0),
          ),
          padding: const EdgeInsets.all(1.5),
          child: LayoutBuilder(
            builder: (context, constraints) {
              return Stack(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOutCubic,
                    width: constraints.maxWidth * clampedProgress,
                    decoration: BoxDecoration(
                      color: fillColor,
                      borderRadius: BorderRadius.circular(3.5),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}
