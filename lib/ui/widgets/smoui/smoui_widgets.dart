import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/game_theme.dart';
import '../../../core/theme/smoui_theme.dart';

/// Controller to trigger the signature smoui error shake animation.
class SmouiShakeController extends ChangeNotifier {
  void shake() {
    notifyListeners();
  }
}

/// Shakes children horizontally with smoui's dampening oscillation [0, -9, 8, -5, 3, 0].
class SmouiShake extends StatefulWidget {
  final Widget child;
  final SmouiShakeController? controller;

  const SmouiShake({super.key, required this.child, this.controller});

  @override
  State<SmouiShake> createState() => _SmouiShakeState();
}

class _SmouiShakeState extends State<SmouiShake>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctl;

  @override
  void initState() {
    super.initState();
    _ctl = AnimationController(vsync: this, duration: SmouiTheme.shakeDuration);
    widget.controller?.addListener(_onShakeRequest);
  }

  @override
  void didUpdateWidget(covariant SmouiShake oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?.removeListener(_onShakeRequest);
      widget.controller?.addListener(_onShakeRequest);
    }
  }

  @override
  void dispose() {
    widget.controller?.removeListener(_onShakeRequest);
    _ctl.dispose();
    super.dispose();
  }

  void _onShakeRequest() {
    if (mounted) {
      HapticFeedback.mediumImpact();
      _ctl.forward(from: 0.0);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.of(context).disableAnimations) {
      return widget.child;
    }

    return AnimatedBuilder(
      animation: _ctl,
      builder: (context, child) {
        final t = _ctl.value;
        // Dampened sine oscillation matching smoui's [0, -9, 8, -5, 3, 0] curve
        final offset = t == 0.0 || t == 1.0
            ? 0.0
            : math.sin(t * math.pi * 6.0) * 20.0 * (1.0 - t);
        return Transform.translate(offset: Offset(offset, 0), child: child);
      },
      child: widget.child,
    );
  }
}

/// smoui flat-fill card widget with signature 28px border radius.
class SmouiCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final double maxWidth;

  const SmouiCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(SmouiTheme.cardPadding),
    this.color,
    this.maxWidth = 440,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = color ?? SmouiTheme.surfaceOf(isDark);

    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Container(
          width: double.infinity,
          padding: padding,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(SmouiTheme.radiusCard),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// smoui flat text input with smooth fill-change focus transition.
class SmouiInput extends StatefulWidget {
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String hint;
  final String? label;
  final Widget? prefix;
  final Widget? suffix;
  final String? error;
  final bool obscureText;
  final TextInputType keyboardType;
  final TextInputAction textInputAction;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool enabled;

  const SmouiInput({
    super.key,
    this.controller,
    this.focusNode,
    required this.hint,
    this.label,
    this.prefix,
    this.suffix,
    this.error,
    this.obscureText = false,
    this.keyboardType = TextInputType.text,
    this.textInputAction = TextInputAction.next,
    this.onChanged,
    this.onSubmitted,
    this.enabled = true,
  });

  @override
  State<SmouiInput> createState() => _SmouiInputState();
}

class _SmouiInputState extends State<SmouiInput> {
  FocusNode? _internalFocusNode;
  FocusNode get _effectiveFocusNode =>
      widget.focusNode ?? (_internalFocusNode ??= FocusNode());

  bool _isFocused = false;

  @override
  void initState() {
    super.initState();
    _effectiveFocusNode.addListener(_handleFocusChange);
  }

  @override
  void didUpdateWidget(covariant SmouiInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      (oldWidget.focusNode ?? _internalFocusNode)?.removeListener(
        _handleFocusChange,
      );
      _effectiveFocusNode.addListener(_handleFocusChange);
    }
  }

  @override
  void dispose() {
    _effectiveFocusNode.removeListener(_handleFocusChange);
    _internalFocusNode?.dispose();
    super.dispose();
  }

  void _handleFocusChange() {
    if (mounted && _isFocused != _effectiveFocusNode.hasFocus) {
      setState(() {
        _isFocused = _effectiveFocusNode.hasFocus;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hasError = widget.error != null && widget.error!.isNotEmpty;

    // Clean flat fill without flashing a pink/red tint on error
    final fillColor = _isFocused
        ? SmouiTheme.inputFocusFillOf(isDark)
        : SmouiTheme.inputFillOf(isDark);

    final textPrimary = SmouiTheme.textPrimaryOf(isDark);
    final textMuted = SmouiTheme.textMutedOf(isDark);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.label != null) ...[
          Text(
            widget.label!,
            style: TextStyle(
              fontFamily: GameTextStyles.bodyFamily,
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: hasError
                  ? GameTheme.accentRuby
                  : (_isFocused
                        ? SmouiTheme.accentOf(isDark)
                        : SmouiTheme.textSecondaryOf(isDark)),
            ),
          ),
          const SizedBox(height: 6),
        ],
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            color: fillColor,
            borderRadius: BorderRadius.circular(SmouiTheme.radiusInput),
            border: Border.all(
              color: hasError
                  ? GameTheme.accentRuby
                  : (_isFocused
                        ? SmouiTheme.accentOf(isDark)
                        : SmouiTheme.borderSubtleOf(isDark)),
              width: _isFocused || hasError ? 1.5 : 1.0,
            ),
          ),
          child: TextField(
            controller: widget.controller,
            focusNode: _effectiveFocusNode,
            obscureText: widget.obscureText,
            keyboardType: widget.keyboardType,
            textInputAction: widget.textInputAction,
            enabled: widget.enabled,
            onChanged: widget.onChanged,
            onSubmitted: widget.onSubmitted,
            style: TextStyle(
              fontFamily: GameTextStyles.bodyFamily,
              fontSize: 14.5,
              fontWeight: FontWeight.w500,
              color: textPrimary,
            ),
            decoration: InputDecoration(
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              errorBorder: InputBorder.none,
              focusedErrorBorder: InputBorder.none,
              disabledBorder: InputBorder.none,
              filled: false,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 15,
              ),
              hintText: widget.hint,
              hintStyle: TextStyle(
                fontFamily: GameTextStyles.bodyFamily,
                fontSize: 13.5,
                color: textMuted,
              ),
              prefixIcon: widget.prefix,
              suffixIcon: widget.suffix,
            ),
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: 5),
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Text(
              widget.error!,
              style: const TextStyle(
                fontFamily: GameTextStyles.bodyFamily,
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
                color: GameTheme.accentRuby,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// smoui flat action button with spring press physics.
class SmouiButton extends StatefulWidget {
  final String text;
  final VoidCallback? onTap;
  final Widget? icon;
  final bool loading;
  final Color? color;
  final Color? textColor;
  final double height;
  final double width;
  final bool isSecondary;

  const SmouiButton({
    super.key,
    required this.text,
    this.onTap,
    this.icon,
    this.loading = false,
    this.color,
    this.textColor,
    this.height = 50,
    this.width = double.infinity,
    this.isSecondary = false,
  });

  @override
  State<SmouiButton> createState() => _SmouiButtonState();
}

class _SmouiButtonState extends State<SmouiButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final enabled = widget.onTap != null && !widget.loading;

    final baseColor =
        widget.color ??
        (widget.isSecondary
            ? SmouiTheme.surfaceElevatedOf(isDark)
            : SmouiTheme.accentOf(isDark));

    final textColor =
        widget.textColor ??
        (widget.isSecondary
            ? SmouiTheme.textPrimaryOf(isDark)
            : SmouiTheme.onAccentOf(isDark));

    final effectiveColor = enabled
        ? baseColor
        : baseColor.withValues(alpha: 0.45);

    return AnimatedScale(
      scale: _pressed ? 0.98 : 1.0,
      duration: const Duration(milliseconds: 100),
      curve: Curves.easeOutCubic,
      // minHeight so the button grows with large text instead of clipping,
      // with a 48dp tap floor for short call sites.
      child: SizedBox(
        width: widget.width,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: widget.height < 48 ? 48 : widget.height,
          ),
          child: Material(
            color: effectiveColor,
            borderRadius: BorderRadius.circular(SmouiTheme.radiusButton),
            child: InkWell(
              onTap: enabled ? widget.onTap : null,
              onTapDown: enabled
                  ? (_) => setState(() => _pressed = true)
                  : null,
              onTapUp: enabled ? (_) => setState(() => _pressed = false) : null,
              onTapCancel: () => setState(() => _pressed = false),
              borderRadius: BorderRadius.circular(SmouiTheme.radiusButton),
              child: Center(
                child: widget.loading
                    ? SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          valueColor: AlwaysStoppedAnimation<Color>(textColor),
                        ),
                      )
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Flexible(
                            child: Text(
                              widget.text,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: GameTextStyles.bodyFamily,
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.2,
                                color: textColor,
                              ),
                            ),
                          ),
                          if (widget.icon != null) ...[
                            const SizedBox(width: 8),
                            widget.icon!,
                          ],
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// smoui password strength meter: single spring rail that fills smoothly.
class SmouiPasswordMeter extends StatelessWidget {
  final String password;

  const SmouiPasswordMeter({super.key, required this.password});

  @override
  Widget build(BuildContext context) {
    if (password.isEmpty) return const SizedBox.shrink();

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hasMinLength = password.length >= 8;
    final hasUppercase = RegExp(r'[A-Z]').hasMatch(password);
    final hasNumber = RegExp(r'[0-9]').hasMatch(password);
    final hasSymbol = RegExp(r'[!@#\$%^&*(),.?":{}|<>]').hasMatch(password);

    int score = 0;
    if (hasMinLength) score++;
    if (hasUppercase) score++;
    if (hasNumber) score++;
    if (hasSymbol) score++;

    Color railColor;
    String labelText;
    switch (score) {
      case 1:
        railColor = GameTheme.accentRuby;
        labelText = 'Weak';
        break;
      case 2:
        railColor = const Color(0xFFD49B35);
        labelText = 'Fair';
        break;
      case 3:
        railColor = GameTheme.amberText(isDark);
        labelText = 'Good';
        break;
      case 4:
        railColor = SmouiTheme.accentOf(isDark);
        labelText = 'Strong';
        break;
      default:
        railColor = SmouiTheme.borderSubtleOf(isDark);
        labelText = 'Too short';
    }

    final double fillRatio = (score / 4.0).clamp(0.1, 1.0);

    return Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Container(
                  height: 4,
                  decoration: BoxDecoration(
                    color: SmouiTheme.surfaceElevatedOf(isDark),
                    borderRadius: BorderRadius.circular(2),
                  ),
                  alignment: Alignment.centerLeft,
                  child: AnimatedFractionallySizedBox(
                    duration: const Duration(milliseconds: 260),
                    curve: Curves.easeOutCubic,
                    widthFactor: fillRatio,
                    child: Container(
                      decoration: BoxDecoration(
                        color: railColor,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 200),
                style: TextStyle(
                  fontFamily: GameTextStyles.bodyFamily,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: railColor,
                ),
                child: Text(labelText),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              _buildCriteriaTag('8+ chars', hasMinLength, isDark),
              _buildCriteriaTag('1 uppercase', hasUppercase, isDark),
              _buildCriteriaTag('1 number', hasNumber, isDark),
              _buildCriteriaTag('1 symbol', hasSymbol, isDark),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCriteriaTag(String label, bool met, bool isDark) {
    final activeCol = met
        ? SmouiTheme.accentOf(isDark)
        : SmouiTheme.textMutedOf(isDark);
    final bgCol = met
        ? activeCol.withValues(alpha: 0.12)
        : SmouiTheme.surfaceElevatedOf(isDark);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: bgCol,
        borderRadius: BorderRadius.circular(SmouiTheme.radiusTag),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            met ? Icons.check_circle_rounded : Icons.circle_outlined,
            size: 11,
            color: activeCol,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontFamily: GameTextStyles.bodyFamily,
              fontSize: 10.5,
              fontWeight: met ? FontWeight.w700 : FontWeight.w500,
              color: activeCol,
            ),
          ),
        ],
      ),
    );
  }
}
