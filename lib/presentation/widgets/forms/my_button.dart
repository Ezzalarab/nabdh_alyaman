import 'package:flutter/material.dart';

import '../../resources/values_manager.dart';
import 'button_styles.dart';

/// The three button levels of the app. Colours and text come from the theme.
enum MyButtonVariant { primary, secondary, text }

class MyButton extends StatelessWidget {
  const MyButton({
    super.key,
    required this.title,
    required this.onPressed,
    this.variant = MyButtonVariant.primary,
    this.destructive = false,
    this.icon,
    this.minWidth = 200,
  });

  final String title;
  final VoidCallback? onPressed;
  final MyButtonVariant variant;

  /// Cancelling or deleting something: outlined in the error colour.
  final bool destructive;
  final IconData? icon;
  final double minWidth;

  @override
  Widget build(BuildContext context) {
    final label = Text(title, textAlign: TextAlign.center);
    final size = Size(minWidth.isFinite ? minWidth : 64, AppSize.s48);
    final sizeStyle = ButtonStyle(
      // An infinite minWidth means "fill the parent".
      minimumSize: WidgetStatePropertyAll(size),
    );
    final glyph = icon == null ? null : Icon(icon, size: AppSize.s20);
    final Widget button;
    if (destructive) {
      button = OutlinedButton.icon(
        style: destructiveOutlinedStyle(context).merge(sizeStyle),
        onPressed: onPressed,
        icon: glyph,
        label: label,
      );
    } else {
      button = switch (variant) {
        MyButtonVariant.primary => FilledButton.icon(
          style: sizeStyle,
          onPressed: onPressed,
          icon: glyph,
          label: label,
        ),
        MyButtonVariant.secondary => OutlinedButton.icon(
          style: sizeStyle,
          onPressed: onPressed,
          icon: glyph,
          label: label,
        ),
        MyButtonVariant.text => TextButton.icon(
          style: sizeStyle,
          onPressed: onPressed,
          icon: glyph,
          label: label,
        ),
      };
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSize.s10),
      child: minWidth.isFinite
          ? button
          : SizedBox(width: double.infinity, child: button),
    );
  }
}
