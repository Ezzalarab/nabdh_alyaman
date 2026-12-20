import 'package:flutter/material.dart';

import '../../../domain/entities/blood_types.dart';
import '../../resources/color_manageer.dart';
import '../../resources/constatns.dart';
import '../../resources/strings_manager.dart';
import '../forms/my_dropdown_button_form_field.dart';
import '../forms/my_text_form_field.dart';
import 'registration_validators.dart';

/// Name and blood type.
class ProfileStepFields extends StatelessWidget {
  const ProfileStepFields({
    super.key,
    required this.nameController,
    required this.bloodType,
    required this.onBloodTypeChanged,
  });

  final TextEditingController nameController;
  final String? bloodType;
  final ValueChanged<String?> onBloodTypeChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        MyTextFormField(
          hint: AppStrings.signUpNameHint,
          controller: nameController,
          validator: RegistrationValidators.name,
          suffixIcon: false,
          blurrBorderColor: ColorManager.lightGrey,
          focusBorderColor: ColorManager.lightSecondary,
          fillColor: ColorManager.white,
          icon: const Icon(Icons.person, color: ColorManager.secondary),
        ),
        const SizedBox(height: signUpSpaceBetweenFields),
        MyDropdownButtonFormField(
          hint: AppStrings.signUpBloodTypeHint,
          validator: RegistrationValidators.bloodType,
          // ignore: deprecated_member_use
          value: bloodType,
          items: BloodTypes.bloodTypes,
          blurrBorderColor: ColorManager.lightGrey,
          focusBorderColor: ColorManager.lightSecondary,
          fillColor: ColorManager.white,
          icon: const Icon(Icons.bloodtype_outlined),
          onChange: onBloodTypeChanged,
        ),
      ],
    );
  }
}
