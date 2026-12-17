import 'package:flutter/material.dart';

import '../../resources/color_manageer.dart';

/// One-time welcome note on the home page. Never blocks emergency actions:
/// it sits below the search entry and can be dismissed with one tap.
class OnboardingCard extends StatelessWidget {
  const OnboardingCard({super.key, required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      color: ColorManager.white,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'مرحبًا بك في نبض اليمن.\n'
                  'ابحث عن متبرع بالدم فورًا من الأعلى، أو سجّل كمتبرع لتنقذ حياة. '
                  'قطرة دم تساوي حياة.',
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium!.copyWith(height: 1.5),
                ),
              ),
            ),
            IconButton(
              tooltip: 'إغلاق',
              onPressed: onClose,
              icon: const Icon(Icons.close),
            ),
          ],
        ),
      ),
    );
  }
}
