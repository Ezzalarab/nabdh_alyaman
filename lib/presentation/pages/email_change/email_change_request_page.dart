import 'package:email_validator/email_validator.dart';
import 'package:flutter/material.dart';

import '../../../core/auth/auth_identifier.dart';
import '../../../core/network/api_client.dart';
import '../../../core/phone.dart';
import '../../../data/datasources/remote/email_change_remote.dart';
import '../../../di.dart' as di;
import '../../resources/color_manageer.dart';
import '../../widgets/forms/my_button.dart';

/// Anonymous request to change the email of an account whose owner can no
/// longer use it. Nothing changes at once; the old email is warned.
class EmailChangeRequestPage extends StatefulWidget {
  const EmailChangeRequestPage({super.key, this.initialPhone});
  final String? initialPhone;

  @override
  State<EmailChangeRequestPage> createState() => _EmailChangeRequestPageState();
}

class _EmailChangeRequestPageState extends State<EmailChangeRequestPage> {
  final _form = GlobalKey<FormState>();
  late final _phone = TextEditingController(text: widget.initialPhone ?? '');
  final _email = TextEditingController();
  bool _busy = false;
  bool _done = false;
  String? _error;

  @override
  void dispose() {
    _phone.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    FocusScope.of(context).unfocus();
    if (!(_form.currentState?.validate() ?? false)) return;
    final phone = normalizeAuthIdentifier(_phone.text);
    if (phone == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await EmailChangeRemote(
        di.gi<ApiClient>(),
      ).request(phone: phone, email: _email.text.trim());
      if (mounted) setState(() => _done = true);
    } catch (e) {
      if (mounted) setState(() => _error = emailChangeFailureText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ColorManager.primaryBg,
      appBar: AppBar(
        title: const Text('طلب تغيير البريد'),
        backgroundColor: ColorManager.primaryBg,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: _done
            ? Column(
                key: const Key('email_change_done'),
                children: [
                  const SizedBox(height: 24),
                  const Icon(Icons.check_circle_outline, size: 56),
                  const SizedBox(height: 12),
                  Text(
                    'سيُراجع الطلب بعد 48 ساعة، وسننبّه بريدك القديم.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ],
              )
            : Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'إن لم يعد بإمكانك الوصول إلى بريدك المسجّل، أدخل رقمك والبريد الجديد. '
                      'لا يتغير البريد مباشرة: يصل تنبيه إلى بريدك القديم ويُراجع الطلب بعد 48 ساعة.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),
                    TextFormField(
                      key: const Key('email_change_phone'),
                      controller: _phone,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(labelText: 'رقم هاتفك'),
                      validator: (v) =>
                          isYemenPhone(v) ? null : 'أدخل رقم هاتف يمني صحيح',
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      key: const Key('email_change_email'),
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'البريد الجديد',
                      ),
                      validator: (v) => EmailValidator.validate(v?.trim() ?? '')
                          ? null
                          : 'صيغة البريد الإلكتروني غير صحيحة',
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _error!,
                        style: const TextStyle(color: ColorManager.error),
                        textAlign: TextAlign.center,
                      ),
                    ],
                    const SizedBox(height: 22),
                    MyButton(
                      title: _busy ? 'جارٍ الإرسال…' : 'إرسال الطلب',
                      onPressed: _busy ? null : _send,
                      minWidth: double.infinity,
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
