import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/urls.dart';
import '../../../pages/delete_account_page.dart';
import 'home_drawer_menu_item.dart';

/// رابط سياسة الخصوصية (للجميع).
class PrivacyPolicyDrawerItem extends StatelessWidget {
  const PrivacyPolicyDrawerItem({super.key});

  @override
  Widget build(BuildContext context) {
    return HomeDrawerMenuItem(
      title: 'سياسة الخصوصية',
      icon: Icons.privacy_tip_outlined,
      onTap: () => launchUrl(
        Uri.parse(Urls.privacyPolicy),
        mode: LaunchMode.externalApplication,
      ),
    );
  }
}

/// حذف الحساب (للمستخدم المسجّل فقط).
class DeleteAccountDrawerItem extends StatelessWidget {
  const DeleteAccountDrawerItem({super.key});

  @override
  Widget build(BuildContext context) {
    return HomeDrawerMenuItem(
      title: 'حذف الحساب',
      icon: Icons.person_remove_outlined,
      onTap: () {
        Navigator.of(context).pop();
        Navigator.push<void>(
          context,
          MaterialPageRoute<void>(builder: (_) => const DeleteAccountPage()),
        );
      },
    );
  }
}
