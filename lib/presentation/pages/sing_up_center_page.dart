import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/content/developer_contact.dart';
import '../../data/data_sources/local_data.dart';
import '../blocs/app_config/app_config_bloc.dart';
import '../resources/color_manageer.dart';
import '../widgets/forms/my_button.dart';

/// المراكز لا تُنشأ ذاتيًا في التطبيق — الطلب يُرسَل للفريق عبر رابط
/// تتحكم به لوحة التحكم (`center_signup_link`).
class SignUpCenter extends StatelessWidget {
  const SignUpCenter({super.key});
  static const String routeName = 'sign-up-center';

  @override
  Widget build(BuildContext context) {
    final data = context.read<AppConfigBloc>().data;
    final reportLink = data.reportLink.isNotEmpty
        ? data.reportLink.replaceAll('\\n', '\n')
        : LocalData.initialAppData.reportLink;
    return Scaffold(
      backgroundColor: ColorManager.primaryBg,
      appBar: AppBar(title: const Text('مركز طبي'), centerTitle: true),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'حسابات المراكز الطبية يُنشئها فريق نبض اليمن بعد التنسيق معكم.\n'
              'تواصلوا معنا وسنزوّد مركزكم ببيانات الدخول.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 24),
            MyButton(
              title: 'تواصل لإنشاء حساب مركز',
              icon: Icons.chat_outlined,
              onPressed: () => launchUrl(
                centerSignupUri(
                  centerLink: data.centerSignupLink,
                  reportLink: reportLink,
                ),
                mode: LaunchMode.externalApplication,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
