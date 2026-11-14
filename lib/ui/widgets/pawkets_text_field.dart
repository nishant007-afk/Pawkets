import 'package:flutter/material.dart';

import '../../core/theme/game_theme.dart';

/// Themed text field with focus-glow and inline error pattern.
///
/// Resolves colors from the active theme so both light and dark mode render
/// correctly, and exposes a built-in password visibility toggle.
class PawketsTextField extends StatefulWidget {
  const PawketsTextField({
    super.key,
    this.controller,
    this.isPassword = false,
    this.autofocus = false,
    this.labelText,
    this.hintText,
    this.textInputType,
    this.textInputAction,
    this.onSubmitted,
    this.validator,
    this.prefixIcon,
    this.suffixIcon,
    this.enabled = true,
    this.maxLength,
    this.errorText,
    this.contentPadding,
    this.onChanged,
  });

  final TextEditingController? controller;
  final bool isPassword;
  final bool autofocus;
  final String? labelText;
  final String? hintText;
  final TextInputType? textInputType;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final String? Function(String value)? validator;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final bool enabled;
  final int? maxLength;
  final String? errorText;
  final EdgeInsetsGeometry? contentPadding;
  final ValueChanged<String>? onChanged;

  @override
  State<PawketsTextField> createState() => _PawketsTextFieldState();
}

class _PawketsTextFieldState extends State<PawketsTextField> {
  bool _isFocus = false;
  late bool _hidePass;

  @override
  void initState() {
    super.initState();
    _hidePass = widget.isPassword;
    _isFocus = widget.autofocus;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark
        ? GameTheme.darkTextPrimary
        : GameTheme.lightTextPrimary;
    final textMuted = isDark
        ? GameTheme.darkTextMuted
        : GameTheme.lightTextMuted;
    final borderBase = isDark
        ? GameTheme.darkSurfaceBorder
        : GameTheme.surfaceBorder;
    final fill = isDark ? GameTheme.darkSurfaceCard : GameTheme.surfaceRaised;
    final String? validationError =
        (widget.controller != null &&
            widget.validator != null &&
            widget.controller!.text.isNotEmpty)
        ? widget.validator!(widget.controller!.text)
        : null;
    final hasError =
        (widget.errorText?.isNotEmpty ?? false) ||
        (validationError?.isNotEmpty ?? false);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(GameRadius.md),
            border: Border.all(
              color: hasError
                  ? GameTheme.accentRuby
                  : (_isFocus ? GameTheme.primary : borderBase),
              width: _isFocus ? 1.5 : 1.0,
            ),
            boxShadow: [
              if (_isFocus && !hasError)
                BoxShadow(
                  color: GameTheme.primary.withValues(alpha: 0.25),
                  blurRadius: 1,
                  spreadRadius: 4,
                ),
            ],
          ),
          child: FocusScope(
            onFocusChange: (focus) => setState(() => _isFocus = focus),
            child: TextField(
              controller: widget.controller,
              autofocus: widget.autofocus,
              obscureText: _hidePass,
              enabled: widget.enabled,
              maxLength: widget.maxLength,
              keyboardType: widget.textInputType,
              textInputAction: widget.textInputAction ?? TextInputAction.next,
              onSubmitted: widget.onSubmitted,
              onChanged: widget.onChanged,
              onTapOutside: (_) =>
                  FocusManager.instance.primaryFocus?.unfocus(),
              style: GameTextStyles.pMd.copyWith(color: textPrimary),
              decoration: InputDecoration(
                border: InputBorder.none,
                counterText: '',
                contentPadding:
                    widget.contentPadding ??
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                labelText: widget.labelText,
                labelStyle: GameTextStyles.pMd.copyWith(color: textMuted),
                floatingLabelStyle: GameTextStyles.pMd.copyWith(
                  color: GameTheme.primary,
                ),
                hintText: widget.hintText,
                hintStyle: GameTextStyles.pMd.copyWith(color: textMuted),
                prefixIcon: widget.prefixIcon,
                suffixIcon: widget.isPassword
                    ? IconButton(
                        icon: Icon(
                          _hidePass
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          color: textMuted,
                          size: 20,
                        ),
                        onPressed: () => setState(() => _hidePass = !_hidePass),
                        tooltip: 'Toggle password visibility',
                        constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                      )
                    : widget.suffixIcon,
              ),
            ),
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: 5),
          Text(
            widget.errorText ?? validationError ?? '',
            style: GameTextStyles.pXs.copyWith(color: GameTheme.accentRuby),
          ),
        ],
      ],
    );
  }
}
