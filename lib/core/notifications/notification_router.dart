import 'package:flutter/material.dart';

import '../../presentation/pages/blood_request/blood_request_detail_page.dart';
import '../../presentation/pages/email_change/pending_email_change_page.dart';
import '../../presentation/pages/notfication_page.dart';

/// Request id of a blood-request push, or null for any other payload.
String? bloodRequestIdOf(Map<String, dynamic> data) {
  if (data['type']?.toString() != 'BLOOD_REQUEST') return null;
  final id = data['requestId']?.toString();
  return id == null || id.isEmpty ? null : id;
}

/// Routes FCM `data` payloads to in-app destinations.
class NotificationRouter {
  void handleData(BuildContext context, Map<String, dynamic> data) {
    final type = data['type']?.toString() ?? '';
    final requestId = bloodRequestIdOf(data);
    if (type == 'EMAIL_CHANGE_REQUEST') {
      Navigator.push<void>(
        context,
        MaterialPageRoute<void>(builder: (_) => const PendingEmailChangePage()),
      );
    } else if (requestId != null) {
      Navigator.push<void>(
        context,
        MaterialPageRoute<void>(
          builder: (_) => BloodRequestDetailPage(requestId: requestId),
        ),
      );
    } else if (type == 'BLOOD_REQUEST' ||
        type.startsWith('ADMIN_') ||
        type == 'DONOR_AUTO_SHOWN' ||
        data['category']?.toString() == 'SYSTEM') {
      // Any app notice opens the list, where its text is kept.
      Navigator.push<void>(
        context,
        MaterialPageRoute<void>(builder: (_) => const NotificationPage()),
      );
    }
  }
}
