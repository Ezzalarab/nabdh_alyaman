import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/digits.dart';
import '../../../core/error/failures.dart';
import '../../../di.dart' as di;
import '../../../domain/repositories/auth_repo.dart';
import '../../blocs/auth/auth_bloc.dart';
import '../../blocs/auth/auth_event.dart';

/// Sends a code to the account's email and confirms it. Always dismissible.
/// Talks to the repository itself, so the signed-in state is never disturbed
/// until the email is actually confirmed.
Future<void> showEmailVerifyDialog(BuildContext context, {String? email}) =>
    showDialog<void>(
      context: context,
      builder: (_) =>
          _EmailVerifyDialog(email: email, auth: context.read<AuthBloc>()),
    );

class _EmailVerifyDialog extends StatefulWidget {
  const _EmailVerifyDialog({required this.email, required this.auth});

  final String? email;
  final AuthBloc auth;

  @override
  State<_EmailVerifyDialog> createState() => _EmailVerifyDialogState();
}

class _EmailVerifyDialogState extends State<_EmailVerifyDialog> {
  final _code = TextEditingController();
  bool _sent = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final res = await di.gi<AuthRepo>().sendEmailVerification();
    if (!mounted) return;
    setState(() {
      _busy = false;
      res.fold((f) => _error = getFailureMessage(f), (_) => _sent = true);
    });
  }

  Future<void> _confirm() async {
    final code = toAsciiDigits(_code.text.trim());
    if (code.length < 6) {
      setState(() => _error = 'أدخل الرمز كاملًا');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final res = await di.gi<AuthRepo>().verifyEmail(code: code);
    if (!mounted) return;
    res.fold(
      (f) => setState(() {
        _busy = false;
        _error = getFailureMessage(f);
      }),
      (session) {
        final messenger = ScaffoldMessenger.maybeOf(context);
        Navigator.pop(context);
        widget.auth.add(AuthClaimCompleted(session));
        messenger?.showSnackBar(
          const SnackBar(content: Text('تم تأكيد بريدك بنجاح')),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final email = widget.email ?? '';
    final to = email.isEmpty ? 'بريدك' : email;
    return AlertDialog(
      scrollable: true,
      title: const Text('أكّد بريدك الإلكتروني'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            _sent
                ? 'أرسلنا رمزًا إلى $to. تحقق من البريد غير المرغوب أيضًا.'
                : 'تأكيد $to يحمي حسابك، ويلزم لنشر نداء الاستغاثة.',
            textAlign: TextAlign.center,
          ),
          if (_sent) ...[
            const SizedBox(height: 12),
            TextField(
              key: const Key('verify_email_code'),
              controller: _code,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              maxLength: 8,
              decoration: const InputDecoration(
                hintText: 'الرمز',
                counterText: '',
              ),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('لاحقًا'),
        ),
        if (_sent)
          TextButton(
            onPressed: _busy ? null : _send,
            child: const Text('إعادة الإرسال'),
          ),
        FilledButton(
          onPressed: _busy ? null : (_sent ? _confirm : _send),
          child: Text(_sent ? 'تأكيد' : 'إرسال الرمز'),
        ),
      ],
    );
  }
}
