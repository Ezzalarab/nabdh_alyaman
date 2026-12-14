import 'package:flutter/material.dart';

class MyTextFormField extends StatelessWidget {
  const MyTextFormField({
    super.key,
    this.hint,
    this.style,
    this.icon,
    this.keyBoardType = TextInputType.text,
    this.onChange,
    this.validator,
    this.onSave,
    this.focusBorderColor,
    this.blurrBorderColor,
    this.fillColor,
    this.hintStyle,
    this.isPassword = false,
    this.suffixIcon = true,
    this.readOnly = false,
    this.autofocus = false,
    this.onTap,
    this.controller,
    this.initialValue,
    this.validationMode = AutovalidateMode.onUserInteraction,
  });

  final TextInputType keyBoardType;
  final TextStyle? style;
  final String? hint;
  final ValueChanged<String>? onChange;
  final FormFieldValidator<String>? validator;
  final FormFieldSetter<String>? onSave;
  final Widget? icon;
  final bool suffixIcon;
  final Color? focusBorderColor, blurrBorderColor, fillColor;
  final bool isPassword;
  final TextStyle? hintStyle;
  final bool readOnly;
  final TextEditingController? controller;
  final String? initialValue;
  final AutovalidateMode validationMode;
  final void Function()? onTap;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    // Border, fill, radius and height come from the app InputDecorationTheme.
    // Colours passed by callers only override it when they differ on purpose.
    OutlineInputBorder? border(Color? c, double w) => c == null
        ? null
        : OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: c, width: w),
          );
    return TextFormField(
      controller: controller,
      initialValue: initialValue,
      onTap: onTap,
      onChanged: onChange,
      validator: validator,
      autovalidateMode: validationMode,
      obscureText: isPassword,
      onSaved: onSave,
      keyboardType: keyBoardType,
      // Always start-aligned (right in Arabic) so hints, values and icons
      // line up across every form; digits and emails still render LTR.
      textAlign: TextAlign.start,
      readOnly: readOnly,
      style: style,
      autofocus: autofocus,
      decoration: InputDecoration(
        prefixIcon: suffixIcon ? null : icon,
        suffixIcon: suffixIcon ? icon : null,
        hintText: hint,
        hintStyle: hintStyle,
        fillColor: fillColor,
        enabledBorder: border(blurrBorderColor, 1),
        focusedBorder: border(focusBorderColor, 1.5),
      ),
    );
  }
}
