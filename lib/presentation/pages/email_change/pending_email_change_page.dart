import 'package:flutter/material.dart';

import '../../widgets/setting/pending_email_change_list.dart';

/// Opened from the «طلب تغيير البريد» notice.
class PendingEmailChangePage extends StatelessWidget {
  const PendingEmailChangePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('طلب تغيير البريد')),
      body: const SingleChildScrollView(
        padding: EdgeInsets.all(20),
        child: PendingEmailChangeList(),
      ),
    );
  }
}
