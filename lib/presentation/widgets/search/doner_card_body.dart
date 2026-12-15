// ignore_for_file: depend_on_referenced_packages

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/phone_hidden_message.dart';
import '../../blocs/auth/auth_bloc.dart';
import '../../blocs/auth/auth_state.dart';
import '../../pages/sign_in_page.dart';
import 'report_donor_sheet.dart';

class DonerCardBody extends StatelessWidget {
  const DonerCardBody({
    super.key,
    required this.phone,
    this.donorId = '',
    this.phoneHiddenReason,
  });

  final String phone;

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
                    color: Colors.green,
                    icon: Icons.phone,
                    scheme: 'tel',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _actionButton(
                    color: Colors.amber,
                    icon: Icons.message,
                    scheme: 'sms',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _actionButton(
                    color: const Color(0xFF25D366),
                    icon: Icons.chat,
                    scheme: 'whatsapp',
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
          if (donorId.isNotEmpty)
            TextButton.icon(
              key: const Key('report_donor_button'),
              onPressed: () => _report(context),
              icon: const Icon(Icons.flag_outlined, size: 18),
              label: const Text('إبلاغ عن هذا المتبرع'),
              style: TextButton.styleFrom(foregroundColor: Colors.red.shade700),
            ),
        ],
      ),
    );
  }

  Widget _actionButton({
    required Color color,
    required IconData icon,
    required String scheme,
  }) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () async {
          // universalLinksOnly broke tel:/sms: on iOS; plain launchUrl works.
          if (scheme == 'whatsapp') {
            await launchUrl(
              Uri.parse('https://wa.me/${_whatsappNumber(phone)}'),
              mode: LaunchMode.externalApplication,
            );
            return;
          }
          await launchUrl(Uri(scheme: scheme, path: phone));
        },
        child: SizedBox(
          height: 48,
          child: Icon(icon, color: Colors.white, size: 28),
        ),
      ),
    );
  }
}

/// International digits for wa.me (Yemen +967 when the number is local).
String _whatsappNumber(String raw) {
  var d = raw.replaceAll(RegExp(r'[^0-9]'), '');
  if (d.startsWith('00')) d = d.substring(2);
  if (d.startsWith('967')) return d;
  if (d.startsWith('0')) d = d.substring(1);
  return '967$d';
}
