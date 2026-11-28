import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/urls.dart';
import '../../resources/color_manageer.dart';

/// "بإنشاء الحساب فإنك توافق على شروط الاستخدام وسياسة الخصوصية" مع روابط.
class LegalConsentText extends StatelessWidget {
  const LegalConsentText({super.key});

  Widget _link(String label, String url) => TextButton(
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        onPressed: () => launchUrl(
          Uri.parse(url),
          mode: LaunchMode.externalApplication,
        ),
        child: Text(label, style: const TextStyle(color: ColorManager.link)),
      );

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text('بإنشاء الحساب فإنك توافق على', style: style),
          _link('شروط الاستخدام', Urls.termsOfUse),
          Text('و', style: style),
          _link('سياسة الخصوصية', Urls.privacyPolicy),
        ],
      ),
    );
  }
}
