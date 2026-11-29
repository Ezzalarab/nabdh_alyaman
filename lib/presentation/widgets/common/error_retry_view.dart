import 'package:flutter/material.dart';

import '../../resources/color_manageer.dart';

/// Shared "something went wrong" view with a retry button, used instead of
/// endless loaders or a bare error text.
class ErrorRetryView extends StatelessWidget {
  const ErrorRetryView({super.key, required this.onRetry, this.message});

  final VoidCallback onRetry;
  final String? message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_outlined,
              size: 56,
              color: ColorManager.grey,
            ),
            const SizedBox(height: 12),
            Text(
              (message == null || message!.trim().isEmpty)
                  ? 'تعذّر تحميل البيانات'
                  : message!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: ColorManager.darkGrey),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('إعادة المحاولة'),
            ),
          ],
        ),
      ),
    );
  }
}
