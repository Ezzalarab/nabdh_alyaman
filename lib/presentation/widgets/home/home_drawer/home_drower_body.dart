import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/urls.dart';
import '../../../pages/about_page.dart';
import '../../../pages/sign_in_page.dart';
import '../../../pages/sign_up_page.dart';
import '../../../resources/strings_manager.dart';
import 'home_drawer_menu_item.dart';
import 'legal_drawer_items.dart';
import '../../common/app_list_tile.dart';
import 'report_problem_drawer_item.dart';

class HomeDrawerBody extends StatelessWidget {
  const HomeDrawerBody({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AppListSection(
          title: 'الدخول',
          children: [
            HomeDrawerMenuItem(
              title: AppStrings.homeDrawerSignIn,
              icon: Icons.login_rounded,
              onTap: () {
                Navigator.of(context).pop();
                Navigator.push<void>(
                  context,
                  MaterialPageRoute<void>(builder: (_) => const SignInPage()),
                );
              },
            ),
            HomeDrawerMenuItem(
              title: AppStrings.homeDrawerSignUp,
              icon: Icons.person_add_outlined,
              onTap: () {
                Navigator.of(context).pop();
                Navigator.push<void>(
                  context,
                  MaterialPageRoute<void>(builder: (_) => const SignUpPage()),
                );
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
                final url = Urls.googleStoreAppLink;
                await SharePlus.instance.share(
                  ShareParams(
                    text:
                        'مع تطبيق «نبض اليمن» قد تكون سببًا في إنقاذ حياة\n$url',
                  ),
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
      ],
    );
  }
}
