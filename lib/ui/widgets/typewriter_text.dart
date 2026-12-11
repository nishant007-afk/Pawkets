import 'package:flutter/material.dart';

/// Reveals [text] character by character at a calm, readable pace
/// (default ~31 characters/second), driven by a single [AnimationController]
/// so the crawl stays smooth at display refresh rate.
///
/// Tapping the text completes it instantly. With reduced-motion settings
/// the full text is shown immediately. Screen readers always receive the
/// complete string via semantics.
class TypewriterText extends StatefulWidget {
  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  final Duration perCharacter;

  const TypewriterText(
    this.text, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
    this.perCharacter = const Duration(milliseconds: 32),
  });

  @override
  State<TypewriterText> createState() => _TypewriterTextState();
}

class _TypewriterTextState extends State<TypewriterText>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  Duration _durationFor(String text) {
    final ms = text.length * widget.perCharacter.inMilliseconds;
    // Cap very long lines so the effect never drags on.
    return Duration(milliseconds: ms.clamp(0, 2600));
  }

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: _durationFor(widget.text),
    )..forward();
  }

  @override
  void didUpdateWidget(TypewriterText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text ||
        oldWidget.perCharacter != widget.perCharacter) {
      _controller.duration = _durationFor(widget.text);
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _complete() {
    if (!_controller.isCompleted) {
      _controller.value = 1;
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    return GestureDetector(
      onTap: _complete,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final done = reduceMotion || _controller.isCompleted;
          if (done) {
            return Text(
              widget.text,
              textAlign: widget.textAlign,
              maxLines: widget.maxLines,
              overflow: widget.overflow,
              style: widget.style,
            );
          }
          final count = (_controller.value * widget.text.length).floor();
          final visible = widget.text.substring(0, count);
          final cursorStyle = (widget.style ?? const TextStyle()).copyWith(
            color: (widget.style?.color ?? Colors.black).withValues(
              alpha: 0.55,
            ),
          );
          return Text.rich(
            TextSpan(
              children: [
                TextSpan(text: visible),
                TextSpan(text: '▌', style: cursorStyle),
              ],
            ),
            textAlign: widget.textAlign,
            maxLines: widget.maxLines,
            overflow: widget.overflow,
            style: widget.style,
            semanticsLabel: widget.text,
          );
        },
      ),
    );
  }
}
