import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/failures.dart';
import '../../../core/phone.dart';
import '../../../core/utils.dart';
import '../../../di.dart' as di;
import '../../../domain/entities/donor.dart';
import '../../../domain/repositories/auth_repo.dart';
import '../../blocs/profile/profile_bloc.dart';
import '../../resources/color_manageer.dart';
import '../../resources/values_manager.dart';

/// The phone number, editable in place. A different number is only saved
/// after a code sent to the account's verified email is entered.
class PhoneEditSection extends StatefulWidget {
  const PhoneEditSection({super.key, required this.donor});

  final Donor donor;

  @override
  State<PhoneEditSection> createState() => _PhoneEditSectionState();
}

class _PhoneEditSectionState extends State<PhoneEditSection> {
  late final TextEditingController _controller;
  bool _busy = false;

  String get _current => yemenLocalPhone(widget.donor.phone) ?? '';

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: _current);
    _controller.addListener(() => setState(() {}));
  }

  @override
  void didUpdateWidget(covariant PhoneEditSection old) {
    super.didUpdateWidget(old);
    // The profile was reloaded after a confirmed change.
    if (old.donor.phone != widget.donor.phone &&
        yemenLocalPhone(_controller.text) !=
            yemenLocalPhone(widget.donor.phone)) {
      _controller.text = _current;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String? get _typedLocal => yemenLocalPhone(_controller.text);
  bool get _empty => _controller.text.trim().isEmpty;
  bool get _valid => _typedLocal != null;
  bool get _changed => _valid && _typedLocal != _current;

  String? get _error =>
      _empty || _valid ? null : 'أدخل رقماً يمنياً صحيحاً (مثل 771234567)';

  void _fail(Failure f) => Utils.showSnackBar(
    context: context,
    msg: getFailureMessage(f),
    color: ColorManager.error,
  );

  Future<void> _verify() async {
    final phone = yemenServerPhone(_controller.text);
    if (phone == null || _busy) return;
    setState(() => _busy = true);
    final sent = await di.gi<AuthRepo>().requestPhoneChange(phone);
    if (!mounted) return;
    setState(() => _busy = false);
    final ok = sent.fold((f) {
      _fail(f);
      return false;
    }, (_) => true);
    if (!ok) return;
    await _askCode(phone);
  }

  Future<void> _askCode(String phone) async {
    final code = TextEditingController();
    String? error;
    var checking = false;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('أدخل رمز التحقق'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'أرسلنا رمزاً إلى بريدك الإلكتروني لتأكيد الرقم الجديد.',
              ),
              const SizedBox(height: 12),
              TextField(
                controller: code,
                keyboardType: TextInputType.number,
                autofocus: true,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(
                  errorText: error,
                  hintText: 'الرمز',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: checking ? null : () => Navigator.pop(ctx),
              child: const Text('إلغاء'),
            ),
            TextButton(
              onPressed: checking
                  ? null
                  : () async {
                      if (code.text.trim().length < 4) {
                        setLocal(() => error = 'أدخل الرمز كاملاً');
                        return;
                      }
                      setLocal(() {
                        checking = true;
                        error = null;
                      });
                      final res = await di.gi<AuthRepo>().confirmPhoneChange(
                        phone: phone,
                        code: code.text,
                      );
                      if (!ctx.mounted) return;
                      res.fold(
                        (f) => setLocal(() {
                          checking = false;
                          error = getFailureMessage(f);
                        }),
                        (_) => Navigator.pop(ctx, null),
                      );
                      if (res.isRight() && mounted) {
                        Utils.showSuccessSnackBar(
                          context: context,
                          msg: 'تم تغيير رقم هاتفك',
                        );
                        context.read<ProfileBloc>().add(ProfileLoadRequested());
                      }
                    },
              child: const Text('تأكيد'),
            ),
          ],
        ),
      ),
    );
    code.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppPadding.p20,
        vertical: AppPadding.p8,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            key: const Key('phone_edit_field'),
            controller: _controller,
            keyboardType: TextInputType.phone,
            textDirection: TextDirection.ltr,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9٠-٩+\s-]')),
            ],
            decoration: InputDecoration(
              labelText: 'رقم الهاتف',
              prefixIcon: const Icon(Icons.phone_android),
              errorText: _error,
            ),
          ),
          if (_changed) ...[
            const SizedBox(height: 8),
            FilledButton(
              key: const Key('phone_verify_button'),
              onPressed: _busy ? null : _verify,
              child: _busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('تحقق من الرقم وحفظه'),
            ),
            const SizedBox(height: 4),
            const Text(
              'سنرسل رمز تحقق إلى بريدك الإلكتروني قبل تغيير الرقم.',
              style: TextStyle(fontSize: 12, color: ColorManager.grey),
            ),
          ],
        ],
      ),
    );
  }
}
