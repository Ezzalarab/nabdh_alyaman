import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/urls.dart';
import '../../../blocs/auth/auth_bloc.dart';
import '../../../blocs/auth/auth_event.dart';
import '../../../resources/strings_manager.dart';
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

/// تسجيل الخروج بعد التأكيد. التنقل بعده يتولاه SessionListener.
class LogoutDrawerItem extends StatelessWidget {
  const LogoutDrawerItem({super.key});

  Future<void> _confirm(BuildContext context) async {
    final authBloc = context.read<AuthBloc>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('تسجيل الخروج'),
        content: const Text('هل تريد تسجيل الخروج من حسابك؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('خروج'),
          ),
        ],
      ),
    );
    if (confirmed == true) authBloc.add(AuthLogoutRequested());
  }

  @override
  Widget build(BuildContext context) {
    return HomeDrawerMenuItem(
      title: AppStrings.homeDrawerLogOut,
      icon: Icons.logout_outlined,
      onTap: () => _confirm(context),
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
      destructive: true,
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
