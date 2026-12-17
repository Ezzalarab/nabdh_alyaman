import 'package:flutter/material.dart';
import 'package:nabdh_alyaman/presentation/resources/theme_manager.dart';
import 'package:nabdh_alyaman/core/extensions/extension.dart';
import 'package:nabdh_alyaman/presentation/resources/color_manageer.dart';

class MyDropdownButtonFormField extends StatelessWidget {
  const MyDropdownButtonFormField({
    super.key,
    required this.value,
    required this.onChange,
    required this.items,
    this.icon = const Icon(Icons.menu),
    this.hint = 'Select an item',
    this.focusBorderColor,
    this.blurrBorderColor,
    this.hintColor = ColorManager.grey,
    this.fillColor,
    this.style,
    this.raduis = 10,
    this.validator,
  });

  final String hint;
  final String? value;
  final TextStyle? style;
  final Icon icon;
  final Color hintColor;
  final Color? focusBorderColor, blurrBorderColor;
  final Color? fillColor;
  final List<String> items;
  final Function(String?)? onChange;
  final double raduis;
  final String? Function(String?)? validator;

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder? border(Color? c, double w) => c == null
        ? null
        : OutlineInputBorder(
            borderRadius: BorderRadius.circular(raduis),
            borderSide: BorderSide(color: c, width: w),
          );
    return DropdownButtonFormField<String>(
      // Items grow with the text size instead of clipping it.
      itemHeight: null,
      borderRadius: kDropdownRadius,
      elevation: 3,
      menuMaxHeight: 320,
      icon: const Icon(Icons.keyboard_arrow_down_rounded),
      dropdownColor: ColorManager.white,
      validator: validator,
      style: style,
      isExpanded: true,
      // ignore: deprecated_member_use
      value: value,
      hint: Text(hint, style: TextStyle(color: hintColor)),
      items: items
          .map(
            (item) => DropdownMenuItem<String>(
              // ignore: deprecated_member_use
              value: item,
              child: Text(item.bloodLtr),
            ),
          )
          .toList(),
      onChanged: onChange,
      decoration: InputDecoration(
        prefixIcon: icon,
        fillColor: fillColor,
        enabledBorder: border(blurrBorderColor, 1),
        focusedBorder: border(focusBorderColor, 1.5),
      ),
    );
  }
}
