import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/theme/game_theme.dart';

/// Primary action button with pill shape.
class PawketsButton extends StatefulWidget {
  const PawketsButton({
    super.key,
    required this.text,
    this.onTap,
    this.height = 48,
    this.width = double.infinity,
    this.color,
    this.textColor,
    this.loading = false,
    this.outlined = false,
    this.padding,
    this.textStyle,
  });

  final double height;
  final double width;
  final String text;
  final Color? color;
  final Color? textColor;
  final VoidCallback? onTap;
  final bool loading;
  final bool outlined;
  final EdgeInsetsGeometry? padding;
  final TextStyle? textStyle;

  @override
  State<PawketsButton> createState() => _PawketsButtonState();
}

class _PawketsButtonState extends State<PawketsButton> {
  bool _isHover = false;
  bool _isPressed = false;

  bool get _hoverCapable =>
      kIsWeb ||
      defaultTargetPlatform == TargetPlatform.macOS ||
      defaultTargetPlatform == TargetPlatform.windows ||
      defaultTargetPlatform == TargetPlatform.linux;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final base = widget.color ?? GameTheme.primary;
    final background = widget.outlined
        ? Colors.transparent
        : (_isHover ? GameTheme.primaryDark : base);
    final foreground =
        widget.textColor ??
        (widget.outlined
            ? (isDark ? GameTheme.darkTextPrimary : GameTheme.lightTextPrimary)
            : Colors.white);

    return AnimatedScale(
      scale: _isPressed ? 0.975 : 1.0,
      duration: const Duration(milliseconds: 90),
      curve: GameMotion.standard,
      child: SizedBox(
        height: widget.height,
        width: widget.width,
        child: Listener(
          onPointerDown: (_) {
            if (!widget.loading && widget.onTap != null) {
              setState(() => _isPressed = true);
            }
          },
          onPointerUp: (_) => setState(() => _isPressed = false),
          onPointerCancel: (_) => setState(() => _isPressed = false),
          child: ElevatedButton(
            onPressed: widget.loading ? null : widget.onTap,
            onHover: _hoverCapable ? (v) => setState(() => _isHover = v) : null,
            style: ElevatedButton.styleFrom(
              elevation: 0,
              shadowColor: Colors.transparent,
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.all(
                  Radius.circular(GameRadius.pill),
                ),
              ),
              padding: widget.padding,
              side: widget.outlined
                  ? BorderSide(color: base, width: 1.2)
                  : null,
              backgroundColor: background,
              foregroundColor: foreground,
              disabledBackgroundColor: isDark
                  ? GameTheme.darkSurfaceBorderSubtle
                  : GameTheme.surfaceBorderSubtle,
              disabledForegroundColor: isDark
                  ? GameTheme.darkTextMuted
                  : GameTheme.lightTextMuted,
            ),
            child: widget.loading
                ? SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: foreground,
                    ),
                  )
                : Text(
                    widget.text,
                    style:
                        widget.textStyle ??
                        const TextStyle(
                          fontFamily: GameTextStyles.bodyFamily,
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                        ).copyWith(color: foreground),
                  ),
          ),
        ),
      ),
    );
  }
}
