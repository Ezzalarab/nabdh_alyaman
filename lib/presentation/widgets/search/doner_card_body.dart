// ignore_for_file: depend_on_referenced_packages

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/phone.dart';
import '../../../core/phone_hidden_message.dart';
import '../../blocs/auth/auth_bloc.dart';
import '../../blocs/auth/auth_state.dart';
import '../../pages/sign_in_page.dart';
import 'report_donor_sheet.dart';

class DonerCardBody extends StatelessWidget {
  const DonerCardBody({
    super.key,
    required this.phone,
    this.secondaryPhone = '',
    this.donorId = '',
    this.phoneHiddenReason,
  });

  final String phone;
  final String secondaryPhone;

  /// معرّف المتبرع للإبلاغ عنه؛ فارغ يُخفي زر البلاغ.
  final String donorId;
  final String? phoneHiddenReason;

  void _report(BuildContext context) {
    final auth = context.read<AuthBloc>().state;
    if (auth is! AuthAuthenticated) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('سجّل الدخول أولًا للإبلاغ عن متبرع'),
          action: SnackBarAction(
            label: 'تسجيل الدخول',
            onPressed: () => Navigator.of(
              context,
            ).push(MaterialPageRoute<void>(builder: (_) => const SignInPage())),
          ),
        ),
      );
      return;
    }
    showReportDonorSheet(context, donorId: donorId);
  }

  @override
  Widget build(BuildContext context) {
    final signedIn = context.watch<AuthBloc>().state is AuthAuthenticated;
    final hasPhone = phone.trim().isNotEmpty;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(20),
          bottomRight: Radius.circular(20),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (hasPhone)
            Row(
              children: [
                Expanded(
                  child: _actionButton(
                    color: const Color(0xFF2E7D32),
                    icon: Icons.phone,
                    scheme: 'tel',
                    tooltip: 'اتصال',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _actionButton(
                    color: const Color(0xFF1565C0),
                    icon: Icons.sms_outlined,
                    scheme: 'sms',
                    tooltip: 'رسالة',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _actionButton(
                    color: const Color(0xFF1FA855),
                    svgAsset: 'assets/images/whatsapp.svg',
                    scheme: 'whatsapp',
                    tooltip: 'واتساب',
                  ),
                ),
              ],
            )
          else
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.phone_disabled, color: Colors.grey),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          phoneHiddenMessage(
                            phoneHiddenReason,
                            signedIn: signedIn,
                          ),
                          key: const Key('phone_hidden_message'),
                        ),
                      ),
                    ],
                  ),
                  if (!signedIn && phoneHiddenReason == 'DAILY_LIMIT')
                    TextButton(
                      key: const Key('phone_hidden_login_button'),
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const SignInPage(),
                        ),
                      ),
                      child: const Text('تسجيل الدخول'),
                    ),
                ],
              ),
            ),
          if (hasPhone && secondaryPhone.trim().isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: OutlinedButton.icon(
                key: const Key('second_phone_call'),
                onPressed: () =>
                    launchUrl(Uri(scheme: 'tel', path: secondaryPhone)),
                icon: const Icon(Icons.phone_forwarded_outlined, size: 18),
                label: const Text('اتصال بالرقم الآخر'),
              ),
            ),
          if (donorId.isNotEmpty)
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: IconButton(
                key: const Key('report_donor_button'),
                tooltip: 'إبلاغ عن هذا المتبرع',
                onPressed: () => _report(context),
                icon: const Icon(Icons.flag_outlined, size: 18),
                color: Colors.grey,
                visualDensity: VisualDensity.compact,
              ),
            ),
        ],
      ),
    );
  }

  Widget _actionButton({
    required String scheme,
    required String tooltip,
    required Color color,
    IconData? icon,
    String? svgAsset,
  }) {
    Future<void> open() async {
      // universalLinksOnly broke tel:/sms: on iOS; plain launchUrl works.
      if (scheme == 'whatsapp') {
        await launchUrl(
          Uri.parse('https://wa.me/${_whatsappNumber(phone)}'),
          mode: LaunchMode.externalApplication,
        );
        return;
      }
      await launchUrl(Uri(scheme: scheme, path: phone));
    }

    final glyph = svgAsset != null
        ? SvgPicture.asset(
            svgAsset,
            width: 24,
            height: 24,
            colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
          )
        : Icon(icon, color: color);
    return Tooltip(
      message: tooltip,
      child: OutlinedButton(
        onPressed: open,
        style: OutlinedButton.styleFrom(
          foregroundColor: color,
          backgroundColor: color.withValues(alpha: 0.08),
          side: BorderSide(color: color.withValues(alpha: 0.5)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            glyph,
            Text(
              tooltip,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, color: color),
            ),
          ],
        ),
      ),
    );
  }
}

/// International digits for wa.me (Yemen +967 when the number is local).
String _whatsappNumber(String raw) =>
    yemenServerPhone(raw) ?? raw.replaceAll(RegExp(r'[^0-9]'), '');
