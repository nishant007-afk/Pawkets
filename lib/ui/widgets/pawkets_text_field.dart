import 'package:flutter/material.dart';

import '../../core/theme/game_theme.dart';

/// Clean, modern text field without AI-slop neon glow.
///
/// Features crisp borders, structured persistent top labels, high contrast
/// for light and dark themes, and password visibility toggles.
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
    final textSecondary = isDark
        ? GameTheme.darkTextSecondary
        : GameTheme.lightTextSecondary;
    final textMuted = isDark
        ? GameTheme.darkTextMuted
        : GameTheme.lightTextMuted;
    final borderBase = isDark
        ? GameTheme.darkSurfaceBorder
        : const Color(0xFFE2E8F0);
    final fill = isDark ? GameTheme.darkSurfaceCard : Colors.white;

    final String? validationError =
        (widget.controller != null &&
            widget.validator != null &&
            widget.controller!.text.isNotEmpty)
        ? widget.validator!(widget.controller!.text)
        : null;
    final hasError =
        (widget.errorText?.isNotEmpty ?? false) ||
        (validationError?.isNotEmpty ?? false);

    final activeAccent = isDark ? GameTheme.primaryLight : GameTheme.primary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.labelText != null) ...[
          Text(
            widget.labelText!,
            style: TextStyle(
              fontFamily: GameTextStyles.bodyFamily,
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: hasError
                  ? GameTheme.accentRuby
                  : (_isFocus ? activeAccent : textSecondary),
            ),
          ),
          const SizedBox(height: 6),
        ],
        Container(
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(GameRadius.md),
            border: Border.all(
              color: hasError
                  ? GameTheme.accentRuby
                  : (_isFocus ? activeAccent : borderBase),
              width: _isFocus ? 1.5 : 1.0,
            ),
          ),
          child: FocusScope(
            onFocusChange: (focus) => setState(() => _isFocus = focus),
            child: TextField(
              controller: widget.controller,
              autofocus: widget.autofocus,
              scrollPadding: const EdgeInsets.only(bottom: 140),
              obscureText: _hidePass,
              enabled: widget.enabled,
              maxLength: widget.maxLength,
              keyboardType: widget.textInputType,
              textInputAction: widget.textInputAction ?? TextInputAction.next,
              onSubmitted: widget.onSubmitted,
              onChanged: widget.onChanged,
              onTapOutside: (_) =>
                  FocusManager.instance.primaryFocus?.unfocus(),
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
                counterText: '',
                contentPadding: widget.contentPadding ??
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                hintText: widget.hintText ?? (widget.labelText != null ? 'Enter ${widget.labelText!.toLowerCase()}' : null),
                hintStyle: TextStyle(
                  fontFamily: GameTextStyles.bodyFamily,
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                  color: textMuted,
                ),
                prefixIcon: widget.prefixIcon,
                suffixIcon: widget.isPassword
                    ? IconButton(
                        icon: Icon(
                          _hidePass
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          color: textMuted,
                          size: 19,
                        ),
                        onPressed: () => setState(() => _hidePass = !_hidePass),
                        tooltip: 'Toggle password visibility',
                        constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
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
            style: const TextStyle(
              fontFamily: GameTextStyles.bodyFamily,
              color: GameTheme.accentRuby,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ],
    );
  }
}
