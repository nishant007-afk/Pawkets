import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/game_theme.dart';

/// Tactile 3D Duolingo-style press physics button.
///
/// Features:
/// - 1.5px top/side border with 3.5px bottom lip for physical depth.
/// - On press: translates down +2.5px and reduces bottom border to 1.0px over 60ms.
/// - Fires HapticFeedback.lightImpact() on tap down and springs back smoothly.
class TactileButton extends StatefulWidget {
  final String text;
  final VoidCallback? onPressed;
  final Widget? icon;
  final bool isPrimary;
  final bool outlined;
  final double height;
  final double? width;
  final Color? color;
  final Color? textColor;
  final Color? bottomLipColor;
  final bool loading;
  final EdgeInsetsGeometry? padding;

  const TactileButton({
    super.key,
    required this.text,
    this.onPressed,
    this.icon,
    this.isPrimary = true,
    this.outlined = false,
    this.height = 50,
    this.width = double.infinity,
    this.color,
    this.textColor,
    this.bottomLipColor,
    this.loading = false,
    this.padding,
  });

  @override
  State<TactileButton> createState() => _TactileButtonState();
}

class _TactileButtonState extends State<TactileButton> {
  bool _isPressed = false;

  void _onTapDown(TapDownDetails _) {
    if (widget.onPressed == null || widget.loading) return;
    HapticFeedback.lightImpact();
    setState(() => _isPressed = true);
  }

  void _onTapUp(TapUpDetails _) {
    if (widget.onPressed == null || widget.loading) return;
    setState(() => _isPressed = false);
  }

  void _onTapCancel() {
    if (_isPressed) setState(() => _isPressed = false);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final enabled = widget.onPressed != null && !widget.loading;

    // Resolved colors based on Warm Woodland Tactile palette
    Color fill;
    Color bottomLip;
    Color textCol;
    Color borderColor;

    if (!enabled) {
      fill = isDark ? GameTheme.darkSurfaceElevated : GameTheme.surfaceRaised;
      bottomLip = isDark ? GameTheme.darkSurfaceBorderBottom : GameTheme.surfaceBorderBottom;
      textCol = isDark ? GameTheme.darkTextMuted : GameTheme.lightTextMuted;
      borderColor = isDark ? GameTheme.darkSurfaceBorder : GameTheme.surfaceBorder;
    } else if (widget.outlined) {
      fill = Colors.transparent;
      borderColor = widget.color ?? (isDark ? GameTheme.primaryLight : GameTheme.primary);
      bottomLip = widget.bottomLipColor ?? (isDark ? GameTheme.darkPrimaryBottom : GameTheme.primaryBottom);
      textCol = widget.textColor ?? (isDark ? GameTheme.primaryLight : GameTheme.primary);
    } else if (widget.isPrimary) {
      fill = widget.color ?? (isDark ? GameTheme.primaryLight : GameTheme.primary);
      bottomLip = widget.bottomLipColor ?? (isDark ? GameTheme.darkPrimaryBottom : GameTheme.primaryBottom);
      borderColor = fill;
      textCol = widget.textColor ?? (isDark ? const Color(0xFF0E1712) : Colors.white);
    } else {
      fill = widget.color ?? (isDark ? GameTheme.darkSurfaceCard : Colors.white);
      bottomLip = widget.bottomLipColor ?? (isDark ? GameTheme.darkSurfaceBorderBottom : GameTheme.surfaceBorderBottom);
      borderColor = isDark ? GameTheme.darkSurfaceBorder : GameTheme.surfaceBorder;
      textCol = widget.textColor ?? (isDark ? GameTheme.darkTextPrimary : GameTheme.lightTextPrimary);
    }

    final double translateY = _isPressed ? 2.5 : 0.0;
    final double currentBottomWidth = _isPressed ? 1.0 : 3.5;

    Widget content = widget.loading
        ? SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2.2,
              valueColor: AlwaysStoppedAnimation<Color>(textCol),
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (widget.icon != null) ...[
                widget.icon!,
                const SizedBox(width: 8),
              ],
              Text(
                widget.text,
                style: TextStyle(
                  fontFamily: GameTextStyles.bodyFamily,
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.1,
                  color: textCol,
                ),
              ),
            ],
          );

    return SizedBox(
      height: widget.height,
      width: widget.width,
      child: GestureDetector(
        onTapDown: enabled ? _onTapDown : null,
        onTapUp: enabled ? _onTapUp : null,
        onTapCancel: enabled ? _onTapCancel : null,
        onTap: enabled ? widget.onPressed : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 60),
          curve: Curves.easeOut,
          transform: Matrix4.translationValues(0.0, translateY, 0.0),
          padding: widget.padding ?? const EdgeInsets.symmetric(horizontal: 20),
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(GameRadius.pill),
            border: Border(
              top: BorderSide(color: borderColor, width: 1.5),
              left: BorderSide(color: borderColor, width: 1.5),
              right: BorderSide(color: borderColor, width: 1.5),
              bottom: BorderSide(color: bottomLip, width: currentBottomWidth),
            ),
          ),
          alignment: Alignment.center,
          child: content,
        ),
      ),
    );
  }
}

/// Tactile selectable Card container with 3D press physics and high-contrast readable states.
class TactileCard extends StatefulWidget {
  final Widget child;
  final bool isSelected;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final double borderRadius;
  final Color? fillColor;
  final Color? borderColor;
  final Color? bottomLipColor;

  const TactileCard({
    super.key,
    required this.child,
    this.isSelected = false,
    this.onTap,
    this.padding = const EdgeInsets.all(16),
    this.margin = const EdgeInsets.symmetric(vertical: 6),
    this.borderRadius = GameRadius.lg,
    this.fillColor,
    this.borderColor,
    this.bottomLipColor,
  });

  @override
  State<TactileCard> createState() => _TactileCardState();
}

class _TactileCardState extends State<TactileCard> {
  bool _isPressed = false;

  void _onTapDown(TapDownDetails _) {
    if (widget.onTap == null) return;
    HapticFeedback.lightImpact();
    setState(() => _isPressed = true);
  }

  void _onTapUp(TapUpDetails _) {
    if (widget.onTap == null) return;
    setState(() => _isPressed = false);
  }

  void _onTapCancel() {
    if (_isPressed) setState(() => _isPressed = false);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    Color fill;
    Color border;
    Color bottomLip;
    double topSideBorderWidth = 1.5;

    if (widget.isSelected) {
      fill = isDark ? GameTheme.selectedFillDark : GameTheme.selectedFillLight;
      border = isDark ? GameTheme.selectedBorderDark : GameTheme.selectedBorderLight;
      bottomLip = isDark ? const Color(0xFF3B7A56) : const Color(0xFF1B4332);
      topSideBorderWidth = 2.0;
    } else {
      fill = widget.fillColor ?? (isDark ? GameTheme.darkSurfaceCard : Colors.white);
      border = widget.borderColor ?? (isDark ? GameTheme.darkSurfaceBorder : GameTheme.surfaceBorder);
      bottomLip = widget.bottomLipColor ?? (isDark ? GameTheme.darkSurfaceBorderBottom : GameTheme.surfaceBorderBottom);
    }

    final double translateY = _isPressed ? 2.5 : 0.0;
    final double currentBottomWidth = _isPressed ? 1.0 : (widget.isSelected ? 4.0 : 3.5);

    return Padding(
      padding: widget.margin,
      child: GestureDetector(
        onTapDown: widget.onTap != null ? _onTapDown : null,
        onTapUp: widget.onTap != null ? _onTapUp : null,
        onTapCancel: widget.onTap != null ? _onTapCancel : null,
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 60),
          curve: Curves.easeOut,
          transform: Matrix4.translationValues(0.0, translateY, 0.0),
          padding: widget.padding,
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(widget.borderRadius),
            border: Border(
              top: BorderSide(color: border, width: topSideBorderWidth),
              left: BorderSide(color: border, width: topSideBorderWidth),
              right: BorderSide(color: border, width: topSideBorderWidth),
              bottom: BorderSide(color: bottomLip, width: currentBottomWidth),
            ),
          ),
          child: widget.child,
        ),
      ),
    );
  }
}
