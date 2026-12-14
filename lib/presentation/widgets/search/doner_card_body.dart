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
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const SignInPage()),
            ),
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
      width: MediaQuery.of(context).size.width * 0.8,
      padding: const EdgeInsets.symmetric(vertical: 10),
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
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _actionButton(
                  color: Colors.green,
                  icon: Icons.phone,
                  scheme: 'tel',
                ),
                SizedBox(width: MediaQuery.of(context).size.width * 0.05),
                _actionButton(
                  color: Colors.amber,
                  icon: Icons.message,
                  scheme: 'sms',
                ),
              ],
            )
          else
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Row(
                children: [
                  const Icon(Icons.phone_disabled, color: Colors.grey),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      phoneHiddenMessage(phoneHiddenReason, signedIn: signedIn),
                      key: const Key('phone_hidden_message'),
                    ),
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
    return InkWell(
      onTap: () async {
        // universalLinksOnly broke tel:/sms: on iOS; plain launchUrl works.
        await launchUrl(Uri(scheme: scheme, path: phone));
      },
      child: Container(
        height: 50,
        width: 120,
        decoration: BoxDecoration(
          color: color,
          borderRadius: const BorderRadius.only(
            bottomLeft: Radius.circular(10),
            bottomRight: Radius.circular(10),
          ),
        ),
        child: Icon(icon, color: Colors.white, size: 30),
      ),
    );
  }
}
