import 'package:flutter/material.dart';

import 'tactile_widgets.dart';

/// Primary action button with 3D tactile press physics and pill shape.
class PawketsButton extends StatelessWidget {
  const PawketsButton({
    super.key,
    required this.text,
    this.onTap,
    this.height = 50,
    this.width = double.infinity,
    this.color,
    this.textColor,
    this.loading = false,
    this.outlined = false,
    this.padding,
    this.textStyle,
    this.icon,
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
  final Widget? icon;

  @override
  Widget build(BuildContext context) {
    return TactileButton(
      text: text,
      onPressed: onTap,
      icon: icon,
      height: height,
      width: width,
      color: color,
      textColor: textColor,
      loading: loading,
      outlined: outlined,
      padding: padding,
    );
  }
}
