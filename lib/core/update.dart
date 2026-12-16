import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../domain/entities/app_update_policy.dart';
import 'urls.dart';

/// Shows force-update UI from [AppUpdatePolicy] (app-config), not Firestore.
class AppUpdateDialog {
  Future<void> showIfNeeded(
    BuildContext context,
    AppUpdatePolicy policy,
  ) async {
    if (!policy.shouldPrompt || !context.mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: policy.isBlocking ? false : true,
      builder: (ctx) => PopScope(
        canPop: !policy.isBlocking,
        child: AlertDialog(
          title: const Text('يتوفر إصدار جديد'),
          content: Text(policy.message),
          actions: [
            if (!policy.isBlocking)
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('لاحقًا'),
              ),
            ElevatedButton(
              onPressed: () => _launchStore(policy.storeUrl),
              child: const Text('تحديث'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _launchStore(String link) async {
    final url = link.isNotEmpty ? link : Urls.googleStoreAppLink;
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }
}
