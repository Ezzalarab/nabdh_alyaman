import 'package:flutter/material.dart';

import '../../resources/color_manageer.dart';
import '../../resources/constatns.dart';
import '../../resources/strings_manager.dart';
import '../../resources/theme_manager.dart';
import '../forms/my_text_form_field.dart';
import 'location_selection.dart';
import 'registration_validators.dart';

/// Governorate, district and the optional area.
class LocationStepFields extends StatelessWidget {
  const LocationStepFields({
    super.key,
    required this.selection,
    required this.areaController,
  });

  final LocationSelection selection;
  final TextEditingController areaController;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: selection,
      builder: (context, _) => Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          DropdownButtonFormField<int>(
            // Items grow with the text size instead of clipping it.
            itemHeight: null,
            borderRadius: kDropdownRadius,
            elevation: 3,
            menuMaxHeight: 320,
            icon: const Icon(Icons.keyboard_arrow_down_rounded),
            // ignore: deprecated_member_use
            value: selection.stateId,
            hint: const Text('المحافظة'),
            items: selection.states
                .map(
                  (s) => DropdownMenuItem(
                    value: s.stateId,
                    child: Text(s.nameAr, overflow: TextOverflow.ellipsis),
                  ),
                )
                .toList(),
            onChanged: selection.selectState,
            validator: (v) =>
                v == null ? AppStrings.signUpStateCityValidator : null,
          ),
          const SizedBox(height: signUpSpaceBetweenFields),
          DropdownButtonFormField<int>(
            // Items grow with the text size instead of clipping it.
            itemHeight: null,
            borderRadius: kDropdownRadius,
            elevation: 3,
            menuMaxHeight: 320,
            icon: const Icon(Icons.keyboard_arrow_down_rounded),
            // ignore: deprecated_member_use
            value: selection.districtId,
            hint: const Text('المديرية'),
            items: selection.districts
                .where((d) => d.stateId == selection.stateId)
                .map(
                  (d) => DropdownMenuItem(
                    value: d.districtId,
                    child: Text(d.nameAr, overflow: TextOverflow.ellipsis),
                  ),
                )
                .toList(),
            onChanged: selection.selectDistrict,
            validator: (v) =>
                v == null ? AppStrings.signUpStateCityValidator : null,
          ),
          const SizedBox(height: signUpSpaceBetweenFields),
          MyTextFormField(
            hint: 'المنطقة أو الحي (اختياري)',
            controller: areaController,
            validator: RegistrationValidators.area,
            suffixIcon: false,
            blurrBorderColor: ColorManager.lightGrey,
            focusBorderColor: ColorManager.lightSecondary,
            fillColor: ColorManager.white,
            icon: const Icon(Icons.place_outlined),
          ),
          const SizedBox(height: signUpSpaceBetweenFields),
        ],
      ),
    );
  }
}
