import 'package:flutter/material.dart';

import '../../resources/strings_manager.dart';
import '../forms/my_button.dart';

/// Previous / next (or create) under a registration step.
class StepButtons extends StatelessWidget {
  const StepButtons({
    super.key,
    required this.step,
    required this.lastStep,
    required this.onPrevious,
    required this.onNext,
  });

  final int step;
  final int lastStep;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (step > 0)
          Expanded(
            child: MyButton(
              title: AppStrings.signUpPreviousButton,
              onPressed: onPrevious,
              icon: Icons.arrow_back_ios,
              variant: MyButtonVariant.secondary,
            ),
          ),
        if (step > 0) const SizedBox(width: 12),
        Expanded(
          flex: step > 0 ? 2 : 1,
          child: MyButton(
            title: step == lastStep
                ? AppStrings.signUpCreateButton
                : AppStrings.signUpNextButton,
            onPressed: onNext,
          ),
        ),
      ],
    );
  }
}
