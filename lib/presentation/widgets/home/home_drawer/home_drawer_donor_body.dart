import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:share_plus/share_plus.dart';

import '../../../blocs/auth/auth_bloc.dart';
import '../../../blocs/auth/auth_state.dart';
import '../../../../core/urls.dart';
import '../../../../core/utils.dart';
import '../../../blocs/profile/profile_bloc.dart';
import '../../../pages/about_page.dart';
import '../../../pages/setting_page.dart';
import '../../../pages/sign_in_page.dart';
import '../../../resources/strings_manager.dart';
import 'home_drawer_menu_item.dart';
import 'legal_drawer_items.dart';
import '../../common/app_list_tile.dart';
import 'report_problem_drawer_item.dart';

class HomeDrawerDonorBody extends StatelessWidget {
  const HomeDrawerDonorBody({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AppListSection(
          title: 'حسابي',
          children: [
            HomeDrawerMenuItem(
              title: AppStrings.homeDrawerSettings,
              icon: Icons.settings_outlined,
              onTap: () {
                final authed =
                    context.read<AuthBloc>().state is AuthAuthenticated;
                context.read<ProfileBloc>().add(ProfileLoadRequested());
                if (authed) {
                  Navigator.of(context).pop();
                  Navigator.push<void>(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => const SettingPage(),
                    ),
                  );
                } else {
                  Utils.showSnackBar(
                    context: context,
                    msg: AppStrings.homeDrawerSignInFirstToast,
                  );
                  Navigator.push<void>(
                    context,
                    MaterialPageRoute<void>(builder: (_) => const SignInPage()),
                  );
                }
              },
            ),
          ],
        ),
        AppListSection(
          title: 'التطبيق',
          children: [
            HomeDrawerMenuItem(
              title: 'مشاركة التطبيق',
              icon: Icons.share,
              onTap: () async {
                final appUrl = Urls.googleStoreAppLink;
                const messagePrefix =
                    'مع تطبيق «نبض اليمن» قد تكون سببًا في إنقاذ حياة';
                await SharePlus.instance.share(
                  ShareParams(text: '$messagePrefix\n\n$appUrl'),
                );
              },
            ),
            HomeDrawerMenuItem(
              title: AppStrings.homeDrawerAboutApp,
              icon: Icons.info_outline,
              onTap: () {
                Navigator.of(context).pop();
                Navigator.push<void>(
                  context,
                  MaterialPageRoute<void>(builder: (_) => const AboutPage()),
                );
              },
            ),
            const PrivacyPolicyDrawerItem(),
            const ReportProblemDrawerItem(),
          ],
        ),
        AppListSection(
          title: 'الحساب',
          children: [const LogoutDrawerItem(), const DeleteAccountDrawerItem()],
        ),
      ],
    );
  }
}
