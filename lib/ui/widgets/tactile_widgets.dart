import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/game_theme.dart';

/// Tactile 3D Duolingo-style press physics button.
///
/// Features:
/// - 1.5px top/side border with a physical 3.0px 3D bottom lip shadow.
/// - On press: translates down +2.0px, scales to 0.985, and compresses bottom lip to 0.8px over 70ms.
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

    // Resolved colors based on Warm Terracotta & Oat palette
    Color fill;
    Color bottomLip;
    Color textCol;
    Color borderColor;

    if (widget.loading) {
      fill = isDark ? const Color(0xFF382E28) : const Color(0xFFC4BBB1);
      bottomLip = Colors.transparent;
      borderColor = fill;
      textCol = Colors.white;
    } else if (!enabled) {
      fill = GameTheme.disabledFillOf(isDark);
      bottomLip = Colors.transparent;
      textCol = GameTheme.textMutedOf(isDark);
      borderColor = GameTheme.borderOf(isDark);
    } else if (widget.outlined) {
      fill = Colors.transparent;
      borderColor = widget.color ?? GameTheme.primaryOf(isDark);
      bottomLip =
          widget.bottomLipColor ??
          (isDark
              ? GameTheme.darkPrimaryBottom.withValues(alpha: 0.45)
              : GameTheme.primaryBottom.withValues(alpha: 0.35));
      textCol = widget.textColor ?? GameTheme.primaryOf(isDark);
    } else if (widget.isPrimary) {
      fill = widget.color ?? GameTheme.primaryOf(isDark);
      bottomLip = widget.bottomLipColor ?? GameTheme.primaryBottomOf(isDark);
      borderColor = fill;
      // Ensure high contrast whether default primaryOf(isDark) or custom color is used
      final defaultFillLum = fill.computeLuminance();
      textCol =
          widget.textColor ??
          (defaultFillLum > 0.32 ? const Color(0xFF141110) : Colors.white);
    } else {
      fill = widget.color ?? GameTheme.surfaceOf(isDark);
      bottomLip = widget.bottomLipColor ?? GameTheme.borderBottomOf(isDark);
      borderColor = GameTheme.borderOf(isDark);
      textCol = widget.textColor ?? GameTheme.textPrimaryOf(isDark);
    }

    final double translateY = _isPressed ? 2.0 : 0.0;
    final double lipDepth = (!enabled || widget.loading)
        ? 0.0
        : (_isPressed ? 0.8 : 2.8);

    Widget content = widget.loading
        ? SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2.2,
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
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
              Flexible(
                child: Text(
                  widget.text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: GameTextStyles.bodyFamily,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.1,
                    color: textCol,
                  ),
                ),
              ),
            ],
          );

    // minHeight (not a fixed height) so the button can grow with large
    // accessibility text instead of clipping, with a 48dp tap floor even
    // when a call site asks for a shorter button.
    // double.infinity width means "as wide as offered", but unbounded
    // parents (e.g. a Row) cannot offer a width: shrink-wrap there
    // instead of forcing infinite constraints onto the child.
    return LayoutBuilder(
      builder: (context, constraints) {
        final effectiveWidth = widget.width == double.infinity
            ? (constraints.maxWidth.isFinite ? constraints.maxWidth : null)
            : widget.width;
        return SizedBox(
          width: effectiveWidth,
          child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: widget.height < 48 ? 48 : widget.height,
        ),
        child: Semantics(
          button: true,
          enabled: enabled,
          label: widget.text,
          child: ExcludeSemantics(
            child: GestureDetector(
              onTapDown: enabled ? _onTapDown : null,
              onTapUp: enabled ? _onTapUp : null,
              onTapCancel: enabled ? _onTapCancel : null,
              onTap: enabled ? widget.onPressed : null,
              child: AnimatedScale(
                scale: _isPressed ? 0.985 : 1.0,
                duration: const Duration(milliseconds: 70),
                curve: Curves.easeOutCubic,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 70),
                  curve: Curves.easeOut,
                  transform: Matrix4.translationValues(0.0, translateY, 0.0),
                  padding:
                      widget.padding ??
                      const EdgeInsets.symmetric(horizontal: 20),
                  decoration: BoxDecoration(
                    color: fill,
                    borderRadius: BorderRadius.circular(GameRadius.pill),
                    border: Border.all(
                      color: borderColor,
                      width: widget.outlined ? 1.5 : 1.0,
                    ),
                    boxShadow: lipDepth > 0
                        ? [
                            BoxShadow(
                              color: bottomLip,
                              offset: Offset(0, lipDepth),
                              blurRadius: 0,
                            ),
                          ]
                        : const [],
                  ),
                  alignment: Alignment.center,
                  child: content,
                ),
              ),
            ),
          ),
        ),
          ),
        );
      },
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
    double topSideBorderWidth = 1.4;

    if (widget.isSelected) {
      fill = isDark ? GameTheme.selectedFillDark : GameTheme.selectedFillLight;
      border = isDark
          ? GameTheme.selectedBorderDark
          : GameTheme.selectedBorderLight;
      bottomLip = isDark
          ? GameTheme.darkPrimaryBottom
          : GameTheme.primaryBottom;
      topSideBorderWidth = 1.8;
    } else {
      fill =
          widget.fillColor ??
          (isDark ? GameTheme.darkSurfaceCard : Colors.white);
      border =
          widget.borderColor ??
          (isDark ? GameTheme.darkSurfaceBorder : GameTheme.surfaceBorder);
      bottomLip =
          widget.bottomLipColor ??
          (isDark
              ? GameTheme.darkSurfaceBorderBottom
              : GameTheme.surfaceBorderBottom);
    }

    final double translateY = _isPressed ? 2.0 : 0.0;
    final double currentBottomWidth = _isPressed
        ? 0.8
        : (widget.isSelected ? 3.2 : 2.5);

    return Padding(
      padding: widget.margin,
      child: GestureDetector(
        onTapDown: widget.onTap != null ? _onTapDown : null,
        onTapUp: widget.onTap != null ? _onTapUp : null,
        onTapCancel: widget.onTap != null ? _onTapCancel : null,
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _isPressed ? 0.988 : 1.0,
          duration: const Duration(milliseconds: 70),
          curve: Curves.easeOutCubic,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 70),
            curve: Curves.easeOut,
            transform: Matrix4.translationValues(0.0, translateY, 0.0),
            padding: widget.padding,
            decoration: BoxDecoration(
              color: fill,
              borderRadius: BorderRadius.circular(widget.borderRadius),
              border: Border.all(color: border, width: topSideBorderWidth),
              boxShadow: [
                BoxShadow(
                  color: bottomLip,
                  offset: Offset(0, currentBottomWidth),
                  blurRadius: 0,
                ),
              ],
            ),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

/// Lightweight spring press-scale micro-animation wrapper for cards, tiles, and badges.
class TactilePress extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double pressedScale;
  final bool enableHaptics;

  const TactilePress({
    super.key,
    required this.child,
    this.onTap,
    this.pressedScale = 0.97,
    this.enableHaptics = true,
  });

  @override
  State<TactilePress> createState() => _TactilePressState();
}

class _TactilePressState extends State<TactilePress> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.onTap != null
          ? (_) {
              if (widget.enableHaptics) HapticFeedback.selectionClick();
              setState(() => _pressed = true);
            }
          : null,
      onTapUp: widget.onTap != null
          ? (_) => setState(() => _pressed = false)
          : null,
      onTapCancel: () {
        if (_pressed) setState(() => _pressed = false);
      },
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? widget.pressedScale : 1.0,
        duration: const Duration(milliseconds: 90),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

/// Gentle staggered fade + upward slide micro-animation for list items and sections.
class StaggeredEntrance extends StatelessWidget {
  final int index;
  final Widget child;

  const StaggeredEntrance({
    super.key,
    required this.index,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final delayMs = (index.clamp(0, 8) * 35);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 280 + delayMs),
      curve: Curves.easeOutCubic,
      builder: (context, v, c) {
        return Opacity(
          opacity: v,
          child: Transform.translate(
            offset: Offset(0, (1.0 - v) * 10.0),
            child: c,
          ),
        );
      },
      child: child,
    );
  }
}
