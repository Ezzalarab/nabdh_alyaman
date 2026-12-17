import 'package:flutter/material.dart';

import '../../resources/color_manageer.dart';

/// What the app shows for a stored urgency. `HIGH` and `CRITICAL` (older
/// requests) are both "urgent"; `NORMAL` is a replacement request.
String urgencyLabel(String value) {
  switch (value) {
    case 'HIGH':
    case 'CRITICAL':
      return 'عاجل';
    default:
      return 'تعويض';
  }
}

/// The two kinds of request. Replacement is the default and comes first.
class UrgencySelector extends StatelessWidget {
  const UrgencySelector({
    super.key,
    required this.value,
    required this.onChanged,
    this.errorText,
  });

  final String? value;
  final ValueChanged<String> onChanged;
  final String? errorText;

  static const _options = [
    ('NORMAL', 'تعويض', 'المريض أُسعف من رصيد المركز، ونحتاج تعويضه'),
    ('CRITICAL', 'عاجل', 'المريض يحتاج الدم الآن'),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('نوع الطلب *', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        for (final (key, title, description) in _options)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(
                color: value == key ? ColorManager.primary : ColorManager.grey1,
                width: value == key ? 2 : 1,
              ),
            ),
            child: ListTile(
              onTap: () => onChanged(key),
              leading: Icon(
                value == key
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                color: value == key ? ColorManager.primary : ColorManager.grey,
              ),
              title: Text(title),
              subtitle: Text(description),
            ),
          ),
        if (errorText != null)
          Text(
            errorText!,
            style: TextStyle(
              color: Theme.of(context).colorScheme.error,
              fontSize: 12,
            ),
          ),
      ],
    );
  }
}
