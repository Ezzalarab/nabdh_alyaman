import 'package:flutter/material.dart';

import '../forms/my_text_form_field.dart';

class HospitalFormFields extends StatelessWidget {
  const HospitalFormFields({
    super.key,
    required this.hospitalController,
    required this.patientController,
  });

  final TextEditingController hospitalController;
  final TextEditingController patientController;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MyTextFormField(
          controller: hospitalController,
          hint: 'المستشفى أو المركز الذي سيتوجه إليه المتبرع *',
          validator: (v) =>
              v == null || v.trim().isEmpty ? 'أدخل المستشفى أو المركز' : null,
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
          child: Text(
            'اكتب الاسم كما يعرفه أهل المنطقة',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
        const SizedBox(height: 12),
        MyTextFormField(
          controller: patientController,
          hint: 'اسم المريض (اختياري)',
        ),
      ],
    );
  }
}
