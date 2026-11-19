import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/game_theme.dart';

/// Production-grade 6-box segmented OTP / PIN input widget.
/// Supports auto-focus advance, backspace navigation, paste handling,
/// keyboard navigation, and theme adaptivity.
class OtpDigitInput extends StatefulWidget {
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onCompleted;
  final String? errorText;
  final bool autoFocus;
  final bool enabled;

  const OtpDigitInput({
    super.key,
    this.controller,
    this.onChanged,
    this.onCompleted,
    this.errorText,
    this.autoFocus = false,
    this.enabled = true,
  });

  @override
  State<OtpDigitInput> createState() => _OtpDigitInputState();
}

class _OtpDigitInputState extends State<OtpDigitInput> {
  static const int _codeLength = 6;

  late final List<TextEditingController> _digitControllers;
  late final List<FocusNode> _focusNodes;
  bool _isUpdatingFromExternal = false;

  @override
  void initState() {
    super.initState();
    _digitControllers = List.generate(
      _codeLength,
      (index) => TextEditingController(),
    );
    _focusNodes = List.generate(_codeLength, (index) => FocusNode());

    for (int i = 0; i < _codeLength; i++) {
      final index = i;
      _focusNodes[index].addListener(() {
        if (mounted) setState(() {});
      });
      _focusNodes[index].onKeyEvent = (node, event) {
        if (event is KeyDownEvent &&
            event.logicalKey == LogicalKeyboardKey.backspace) {
          if (_digitControllers[index].text.isEmpty && index > 0) {
            _digitControllers[index - 1].clear();
            _focusNodes[index - 1].requestFocus();
            _syncExternal();
            return KeyEventResult.handled;
          }
        }
        return KeyEventResult.ignored;
      };
    }

    _syncFromExternal();
    widget.controller?.addListener(_handleExternalControllerChange);

    if (widget.autoFocus && widget.enabled) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _focusNodes[0].canRequestFocus) {
          _focusNodes[0].requestFocus();
        }
      });
    }
  }

  @override
  void didUpdateWidget(covariant OtpDigitInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?.removeListener(_handleExternalControllerChange);
      widget.controller?.addListener(_handleExternalControllerChange);
      _syncFromExternal();
    }
  }

  @override
  void dispose() {
    widget.controller?.removeListener(_handleExternalControllerChange);
    for (final c in _digitControllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  void _handleExternalControllerChange() {
    if (_isUpdatingFromExternal) return;
    _syncFromExternal();
  }

  void _syncFromExternal() {
    final text = widget.controller?.text ?? '';
    final digits = text.replaceAll(RegExp(r'\D'), '');
    for (int i = 0; i < _codeLength; i++) {
      final char = i < digits.length ? digits[i] : '';
      if (_digitControllers[i].text != char) {
        _digitControllers[i].text = char;
      }
    }
    if (mounted) setState(() {});
  }

  void _syncExternal() {
    _isUpdatingFromExternal = true;
    final fullCode = _digitControllers.map((c) => c.text).join();
    if (widget.controller != null && widget.controller!.text != fullCode) {
      widget.controller!.text = fullCode;
    }
    widget.onChanged?.call(fullCode);
    if (fullCode.length == _codeLength) {
      widget.onCompleted?.call(fullCode);
    }
    _isUpdatingFromExternal = false;
    if (mounted) setState(() {});
  }

  void _onDigitChanged(int index, String value) {
    // Handle paste of multiple characters
    final digits = value.replaceAll(RegExp(r'\D'), '');
    if (digits.length > 1) {
      for (int i = 0; i < _codeLength; i++) {
        _digitControllers[i].text = i < digits.length ? digits[i] : '';
      }
      final targetIndex = digits.length >= _codeLength
          ? _codeLength - 1
          : digits.length;
      _focusNodes[targetIndex].requestFocus();
      _syncExternal();
      if (digits.length >= _codeLength) {
        FocusScope.of(context).unfocus();
      }
      return;
    }

    if (value.isNotEmpty) {
      // Keep only the last typed character if length is somehow > 1
      if (value.length > 1) {
        _digitControllers[index].text = value.substring(value.length - 1);
      }
      _syncExternal();
      // Auto-advance to next box
      if (index < _codeLength - 1) {
        _focusNodes[index + 1].requestFocus();
      } else {
        _focusNodes[index].unfocus();
      }
    } else {
      _syncExternal();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hasError = widget.errorText != null && widget.errorText!.isNotEmpty;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(_codeLength, (index) {
            return Expanded(
              child: Container(
                margin: EdgeInsets.only(
                  left: index == 0 ? 0 : 4,
                  right: index == _codeLength - 1 ? 0 : 4,
                ),
                child: _buildDigitBox(context, index, isDark, hasError),
              ),
            );
          }),
        ),
        if (hasError) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(
                Icons.error_outline_rounded,
                size: 14,
                color: GameTheme.accentRuby,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  widget.errorText!,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: GameTheme.accentRuby,
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildDigitBox(
    BuildContext context,
    int index,
    bool isDark,
    bool hasError,
  ) {
    final isFocused = _focusNodes[index].hasFocus;
    final hasValue = _digitControllers[index].text.isNotEmpty;

    Color borderColor;
    double borderWidth;

    if (hasError) {
      borderColor = GameTheme.accentRuby;
      borderWidth = 1.5;
    } else if (isFocused) {
      borderColor = isDark ? GameTheme.primaryLight : GameTheme.primary;
      borderWidth = 2.2;
    } else if (hasValue) {
      borderColor = isDark
          ? GameTheme.primary.withValues(alpha: 0.5)
          : GameTheme.primary.withValues(alpha: 0.6);
      borderWidth = 1.5;
    } else {
      borderColor = isDark
          ? GameTheme.darkSurfaceBorder
          : GameTheme.surfaceBorder;
      borderWidth = 1.2;
    }

    final boxBackground = isDark
        ? (isFocused
              ? GameTheme.darkSurfaceElevated
              : (hasValue
                    ? GameTheme.darkSurfaceElevated
                    : GameTheme.darkSurfaceCard))
        : (isFocused
              ? Colors.white
              : (hasValue ? Colors.white : const Color(0xFFF3F5F1)));

    return AnimatedContainer(
      duration: GameMotion.quick,
      height: 54,
      decoration: BoxDecoration(
        color: boxBackground,
        borderRadius: BorderRadius.circular(GameRadius.md),
        border: Border.all(color: borderColor, width: borderWidth),
        boxShadow: isFocused
            ? [
                BoxShadow(
                  color: (isDark ? GameTheme.primaryLight : GameTheme.primary)
                      .withValues(alpha: isDark ? 0.35 : 0.25),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: Center(
        child: TextField(
          controller: _digitControllers[index],
          focusNode: _focusNodes[index],
          enabled: widget.enabled,
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          textAlignVertical: TextAlignVertical.center,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          showCursor: true,
          cursorColor: isDark ? GameTheme.primaryLight : GameTheme.primary,
          cursorWidth: 2.2,
          cursorHeight: 24.0,
          cursorRadius: const Radius.circular(1.0),
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: isDark
                ? GameTheme.darkTextPrimary
                : GameTheme.lightTextPrimary,
            letterSpacing: 0,
          ),
          decoration: const InputDecoration(
            isDense: true,
            filled: false,
            fillColor: Colors.transparent,
            border: InputBorder.none,
            focusedBorder: InputBorder.none,
            enabledBorder: InputBorder.none,
            errorBorder: InputBorder.none,
            disabledBorder: InputBorder.none,
            counterText: '',
            contentPadding: EdgeInsets.zero,
          ),
          onChanged: (val) => _onDigitChanged(index, val),
        ),
      ),
    );
  }
}
