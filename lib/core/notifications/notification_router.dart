import 'package:flutter/material.dart';

import '../../presentation/pages/blood_request/blood_request_detail_page.dart';

/// Request id of a blood-request push, or null for any other payload.
String? bloodRequestIdOf(Map<String, dynamic> data) {
  if (data['type']?.toString() != 'BLOOD_REQUEST') return null;
  final id = data['requestId']?.toString();
  return id == null || id.isEmpty ? null : id;
}

/// Routes FCM `data` payloads to in-app destinations.
class NotificationRouter {
  void handleData(BuildContext context, Map<String, dynamic> data) {
    final type = data['type']?.toString();
    if (type == 'BLOOD_REQUEST') {
      final requestId = bloodRequestIdOf(data);
      if (requestId == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('طلب دم جديد')),
        );
        return;
      }
      Navigator.push<void>(
        context,
        MaterialPageRoute<void>(
          builder: (_) => BloodRequestDetailPage(requestId: requestId),
        ),
      );
    }
  }
}
