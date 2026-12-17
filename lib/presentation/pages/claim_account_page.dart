import 'package:email_validator/email_validator.dart';
import 'package:nabdh_alyaman/presentation/resources/theme_manager.dart';
import 'package:flutter/material.dart';
import '../../core/phone.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:modal_progress_hud_nsn/modal_progress_hud_nsn.dart';

import '../../core/digits.dart';
import '../../core/extensions/extension.dart';
import '../../core/error/failures.dart';
import '../../core/utils.dart';
import '../../di.dart' as di;
import '../../domain/entities/blood_types.dart';
import '../../domain/entities/claim.dart';
import '../../domain/repositories/auth_repo.dart';
import '../auth/auth_navigation.dart';
import '../blocs/auth/auth_bloc.dart';
import '../blocs/auth/auth_event.dart';
import '../blocs/auth/auth_state.dart';
import '../blocs/claim/claim_bloc.dart';
import '../blocs/claim/claim_event.dart';
import '../blocs/claim/claim_state.dart';
import '../resources/color_manageer.dart';
import '../resources/constatns.dart';
import '../widgets/common/loading_widget.dart';
import '../widgets/forms/my_button.dart';
import '../widgets/locations/state_district_picker.dart';
import 'forgot_password_page.dart';
import 'sign_up_page.dart';

const claimTitle = 'لدينا بياناتك كمتبرع، راجعها وأكملها';

/// استعادة حساب متبرع مستورَد: يراجع بياناته المحفوظة ويعدّلها ويضع كلمة مرور
/// ثم يدخل مباشرة.
class ClaimAccountPage extends StatelessWidget {
  const ClaimAccountPage({super.key, this.initialIdentifier, this.bloc});

  static const routeName = '/claim-account';

  /// رقم أو بريد معروف مسبقًا (من تسجيل الدخول)؛ يُبحث عنه فورًا.
  final String? initialIdentifier;

  /// للاختبارات؛ الافتراضي من حاوية الاعتماديات.
  final ClaimBloc? bloc;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<ClaimBloc>(
      create: (_) => bloc ?? di.gi<ClaimBloc>(),
      child: _ClaimView(initialIdentifier: initialIdentifier),
    );
  }
}

class _ClaimView extends StatefulWidget {
  const _ClaimView({this.initialIdentifier});
  final String? initialIdentifier;

  @override
  State<_ClaimView> createState() => _ClaimViewState();
}

class _ClaimViewState extends State<_ClaimView> {
  final _idKey = GlobalKey<FormState>();
  final _idController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final initial = widget.initialIdentifier?.trim();
    if (initial != null && initial.isNotEmpty) {
      _idController.text = initial;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          context.read<ClaimBloc>().add(ClaimLookupRequested(initial));
        }
      });
    }
  }

  @override
  void dispose() {
    _idController.dispose();
    super.dispose();
  }

  void _lookup() {
    FocusScope.of(context).unfocus();
    if (_idKey.currentState?.validate() ?? false) {
      context.read<ClaimBloc>().add(
        ClaimLookupRequested(_idController.text.trim()),
      );
    }
  }

  void _onClaimState(BuildContext context, ClaimState state) {
    if (state is ClaimMessage) {
      if (state.isError) {
        Utils.showFalureSnackBar(context: context, msg: state.message);
      } else {
        Utils.showSuccessSnackBar(context: context, msg: state.message);
      }
    } else if (state is ClaimSuccess) {
      // الجلسة محفوظة؛ نُعلم الحالة العامة فيتولى المستمع أدناه التنقّل.
      context.read<AuthBloc>().add(AuthClaimCompleted(state.session));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ColorManager.primaryBg,
      appBar: AppBar(
        backgroundColor: ColorManager.primaryBg,
        title: const Text('استعادة حساب المتبرع'),
      ),
      body: MultiBlocListener(
        listeners: [
          BlocListener<ClaimBloc, ClaimState>(listener: _onClaimState),
          BlocListener<AuthBloc, AuthState>(
            listener: (context, state) {
              if (state is AuthAuthenticated ||
                  state is AuthNeedsEmailCompletion) {
                Utils.showSuccessSnackBar(
                  context: context,
                  msg: 'تم استعادة حسابك وتسجيل دخولك',
                );
                listenForAuthNavigation(context, state);
              }
            },
          ),
        ],
        child: BlocBuilder<ClaimBloc, ClaimState>(
          builder: (context, state) {
            final busy =
                state is ClaimLookingUp ||
                state is ClaimSubmitting ||
                state is ClaimSuccess;
            return ModalProgressHUD(
              inAsyncCall: busy,
              progressIndicator: const LoadingWidget(),
              child: switch (state) {
                ClaimCodeStep() => _CodeStep(
                  key: ValueKey('code-${state.identifier}'),
                  step: state,
                ),
                ClaimReady() => _ClaimForm(
                  key: ValueKey(state.identifier),
                  ready: state,
                ),
                ClaimNotClaimable() => _NotClaimable(
                  identifier: state.identifier,
                  idController: _idController,
                  idKey: _idKey,
                  onLookup: _lookup,
                ),
                _ => _IdentifierStep(
                  idKey: _idKey,
                  controller: _idController,
                  onLookup: _lookup,
                ),
              },
            );
          },
        ),
      ),
    );
  }
}

class _IdentifierStep extends StatelessWidget {
  const _IdentifierStep({
    required this.idKey,
    required this.controller,
    required this.onLookup,
    this.header,
  });

  final GlobalKey<FormState> idKey;
  final TextEditingController controller;
  final VoidCallback onLookup;
  final Widget? header;

  static String? validate(String? v) {
    final s = toAsciiDigits(v?.trim() ?? '');
    if (s.isEmpty) return 'أدخل رقم هاتفك أو بريدك الإلكتروني';
    final isPhone = isYemenPhone(s);
    if (EmailValidator.validate(s) || isPhone) return null;
    return 'تأكد من صحة رقم الهاتف أو البريد الإلكتروني';
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Form(
        key: idKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ?header,
            Text(
              'أدخل رقم هاتفك أو بريدك للتحقق من وجود بيانات محفوظة لك.',
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 8),
            const Text(
              'أدخل رقم هاتفك أو بريدك لنعرض لك بياناتك المحفوظة لتراجعها وتكمل حسابك.',
            ),
            const SizedBox(height: 20),
            TextFormField(
              key: const Key('claim_identifier'),
              controller: controller,
              keyboardType: TextInputType.emailAddress,
              validator: _IdentifierStep.validate,
              decoration: const InputDecoration(
                labelText: 'رقم الهاتف أو البريد الإلكتروني',
              ),
            ),
            const SizedBox(height: 20),
            MyButton(
              title: 'بحث عن بياناتي',
              onPressed: onLookup,
              minWidth: double.infinity,
            ),
          ],
        ),
      ),
    );
  }
}

/// خطوة الرمز: لا نعرض أي بيانات محفوظة قبل التحقق منه.
class _CodeStep extends StatefulWidget {
  const _CodeStep({super.key, required this.step});
  final ClaimCodeStep step;

  @override
  State<_CodeStep> createState() => _CodeStepState();
}

class _CodeStepState extends State<_CodeStep> {
  final _key = GlobalKey<FormState>();
  final _code = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (_key.currentState?.validate() ?? false) {
      context.read<ClaimBloc>().add(
        ClaimCodeSubmitted(toAsciiDigits(_code.text.trim())),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final masked = widget.step.lookup.masked;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Form(
        key: _key,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'لدينا بيانات متبرع بهذا الرقم',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'أرسلنا رمز تحقق إلى ${masked ?? 'بياناتك المسجّلة'}. أدخله لنعرض لك بياناتك ونكمل حسابك.',
                key: const Key('claim_code_notice'),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              key: const Key('claim_code'),
              controller: _code,
              keyboardType: TextInputType.number,
              maxLength: 6,
              decoration: const InputDecoration(
                labelText: 'رمز التحقق (6 أرقام)',
              ),
              validator: (v) =>
                  RegExp(r'^\d{6}$').hasMatch(toAsciiDigits(v?.trim() ?? ''))
                  ? null
                  : 'أدخل الرمز المكوّن من 6 أرقام',
            ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                onPressed: () =>
                    context.read<ClaimBloc>().add(ClaimCodeResendRequested()),
                child: const Text('إعادة إرسال الرمز'),
              ),
            ),
            const SizedBox(height: 8),
            MyButton(
              key: const Key('claim_verify'),
              title: 'تحقق',
              onPressed: _submit,
              minWidth: double.infinity,
            ),
          ],
        ),
      ),
    );
  }
}

class _NotClaimable extends StatelessWidget {
  const _NotClaimable({
    required this.identifier,
    required this.idController,
    required this.idKey,
    required this.onLookup,
  });

  final String identifier;
  final TextEditingController idController;
  final GlobalKey<FormState> idKey;
  final VoidCallback onLookup;

  @override
  Widget build(BuildContext context) {
    return _IdentifierStep(
      idKey: idKey,
      controller: idController,
      onLookup: onLookup,
      header: Container(
        key: const Key('claim_not_found'),
        margin: const EdgeInsets.only(bottom: 20),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.amber.shade50,
          border: Border.all(color: Colors.amber.shade700),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'لم نجد بيانات متبرع قابلة للاستعادة بهذا الرقم. إن كان لديك حساب فسجّل الدخول، أو استعد كلمة المرور، أو أنشئ حسابًا جديدًا.',
            ),
            Wrap(
              alignment: WrapAlignment.center,
              children: [
                TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          ForgotPasswordPage(initialIdentifier: identifier),
                    ),
                  ),
                  child: const Text('نسيت كلمة المرور'),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const SignUpPage()),
                  ),
                  child: const Text('إنشاء حساب جديد'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ClaimForm extends StatefulWidget {
  const _ClaimForm({super.key, required this.ready});
  final ClaimReady ready;

  @override
  State<_ClaimForm> createState() => _ClaimFormState();
}

class _ClaimFormState extends State<_ClaimForm> {
  static const _genders = [('MALE', 'ذكر'), ('FEMALE', 'أنثى')];

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _code;
  late final TextEditingController _name;
  late final TextEditingController _locality;
  final _email = TextEditingController();
  final _emailCode = TextEditingController();
  bool _emailCodeSent = false;
  bool _sendingEmailCode = false;
  final _password = TextEditingController();

  String? _bloodType;
  String? _gender;
  int? _stateId;
  int? _districtId;
  DateTime? _birthDate;
  bool _hidePassword = true;
  int _step = 0;
  static const _lastStep = 2;

  ClaimLookup get _lookup => widget.ready.lookup;
  ClaimPrefill? get _prefill => _lookup.prefill;

  /// بريد السجل محفوظ لدينا (الرمز يصل إليه)، فلا نطلبه من جديد.
  bool get _hasEmailOnRecord => _lookup.verification == ClaimVerification.email;

  @override
  void initState() {
    super.initState();
    _code = TextEditingController();
    final p = _prefill;
    _name = TextEditingController(text: p?.fullName ?? '');
    _locality = TextEditingController(text: p?.localityText ?? '');
    _bloodType = p != null && BloodTypes.bloodTypes.contains(p.bloodType)
        ? p.bloodType
        : null;
    _gender = p != null && _genders.any((g) => g.$1 == p.gender)
        ? p.gender
        : null;
    _stateId = p?.stateId;
    _districtId = p?.districtId;
    _birthDate = p?.birthDate;
  }

  @override
  void dispose() {
    for (final c in [_code, _name, _locality, _email, _emailCode, _password]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _sendEmailCode() async {
    final email = _email.text.trim();
    if (!EmailValidator.validate(email)) {
      Utils.showFalureSnackBar(
        context: context,
        msg: 'أدخل بريدًا إلكترونيًا صحيحًا أولًا',
      );
      return;
    }
    setState(() => _sendingEmailCode = true);
    final res = await di.gi<AuthRepo>().claimEmailCode(
      identifier: widget.ready.identifier,
      email: email,
    );
    if (!mounted) return;
    setState(() => _sendingEmailCode = false);
    res.fold(
      (f) =>
          Utils.showFalureSnackBar(context: context, msg: getFailureMessage(f)),
      (_) {
        setState(() => _emailCodeSent = true);
        Utils.showSnackBar(
          context: context,
          msg: 'أرسلنا رمزًا إلى $email',
          color: Colors.green,
        );
      },
    );
  }

  void _back() {
    FocusScope.of(context).unfocus();
    if (_step > 0) setState(() => _step--);
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_step == 0 && !_hasEmailOnRecord && !_emailCodeSent) {
      Utils.showFalureSnackBar(
        context: context,
        msg: 'اضغط «إرسال الرمز إلى بريدي» ثم أدخل الرمز',
      );
      return;
    }
    if (_step < _lastStep) {
      setState(() => _step++);
      return;
    }
    if (_stateId == null || _districtId == null) {
      Utils.showFalureSnackBar(
        context: context,
        msg: 'يُرجى اختيار المحافظة والمديرية',
      );
      return;
    }
    final email = toAsciiDigits(_email.text.trim());
    context.read<ClaimBloc>().add(
      ClaimSubmitted(
        ClaimCompleteParams(
          identifier: widget.ready.identifier,
          code: widget.ready.codeInForm
              ? toAsciiDigits(_code.text.trim())
              : null,
          claimToken: widget.ready.claimToken,
          password: _password.text,
          email: _hasEmailOnRecord || email.isEmpty ? null : email,
          emailCode: _hasEmailOnRecord || email.isEmpty
              ? null
              : toAsciiDigits(_emailCode.text.trim()),
          fullName: _name.text.trim(),
          bloodType: _bloodType!,
          gender: (_gender == null || _gender!.isEmpty) ? null : _gender,
          stateId: _stateId,
          districtId: _districtId,
          locationId: _districtId,
          localityText: _locality.text,
          birthDate: _birthDate,
        ),
      ),
    );
  }

  InputDecoration _dec(String label) => InputDecoration(labelText: label);

  static const _titles = ['حسابك', 'بياناتك', 'عنوانك'];

  List<Widget> _accountStep(Widget gap) => [
    if (widget.ready.codeInForm) ...[
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.blue.shade50,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          'أرسلنا رمز تحقق إلى ${_lookup.masked ?? 'بياناتك المسجّلة'}',
          key: const Key('claim_code_notice'),
        ),
      ),
      gap,
      TextFormField(
        key: const Key('claim_code'),
        controller: _code,
        keyboardType: TextInputType.number,
        maxLength: 6,
        decoration: _dec('رمز التحقق (6 أرقام)'),
        validator: (v) =>
            RegExp(r'^\d{6}$').hasMatch(toAsciiDigits(v?.trim() ?? ''))
            ? null
            : 'أدخل الرمز المكوّن من 6 أرقام',
      ),
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton(
          onPressed: () =>
              context.read<ClaimBloc>().add(ClaimCodeResendRequested()),
          child: const Text('إعادة إرسال الرمز'),
        ),
      ),
    ],
    if (!_hasEmailOnRecord) ...[
      TextFormField(
        key: const Key('claim_email'),
        controller: _email,
        keyboardType: TextInputType.emailAddress,
        decoration: _dec('البريد الإلكتروني'),
        validator: (v) {
          final s = v?.trim() ?? '';
          if (s.isEmpty) return 'البريد الإلكتروني مطلوب لاستعادة حسابك';
          return EmailValidator.validate(s)
              ? null
              : 'صيغة البريد الإلكتروني غير صحيحة';
        },
        onChanged: (_) {
          if (_emailCodeSent) setState(() => _emailCodeSent = false);
        },
      ),
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton(
          key: const Key('claim_send_email_code'),
          onPressed: _sendingEmailCode ? null : _sendEmailCode,
          child: Text(
            _emailCodeSent ? 'إعادة إرسال الرمز' : 'إرسال الرمز إلى بريدي',
          ),
        ),
      ),
      if (_emailCodeSent) ...[
        TextFormField(
          key: const Key('claim_email_code'),
          controller: _emailCode,
          keyboardType: TextInputType.number,
          maxLength: 6,
          decoration: _dec('رمز البريد (6 أرقام)'),
          validator: (v) =>
              RegExp(r'^\d{6}$').hasMatch(toAsciiDigits(v?.trim() ?? ''))
              ? null
              : 'أدخل الرمز المرسل إلى بريدك',
        ),
      ],
      gap,
    ],
    TextFormField(
      key: const Key('claim_password'),
      controller: _password,
      obscureText: _hidePassword,
      decoration: _dec('كلمة المرور الجديدة').copyWith(
        suffixIcon: IconButton(
          icon: Icon(
            _hidePassword
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined,
          ),
          onPressed: () => setState(() => _hidePassword = !_hidePassword),
        ),
      ),
      validator: (v) => (v == null || v.length < minCharsOfPassword)
          ? 'كلمة المرور $minCharsOfPassword أحرف على الأقل'
          : null,
    ),
  ];

  List<Widget> _profileStep(Widget gap) => [
    TextFormField(
      key: const Key('claim_name'),
      controller: _name,
      decoration: _dec('الاسم الكامل'),
      validator: (v) => (v?.trim().isEmpty ?? true) ? 'أدخل اسمك' : null,
    ),
    gap,
    DropdownButtonFormField<String>(
      // Items grow with the text size instead of clipping it.
      itemHeight: null,
      borderRadius: kDropdownRadius,
      elevation: 3,
      menuMaxHeight: 320,
      icon: const Icon(Icons.keyboard_arrow_down_rounded),
      key: const Key('claim_blood'),
      // ignore: deprecated_member_use
      value: _bloodType,
      decoration: _dec('فصيلة الدم'),
      items: [
        for (final b in BloodTypes.bloodTypes)
          DropdownMenuItem(value: b, child: Text(b.bloodLtr)),
      ],
      onChanged: (v) => setState(() => _bloodType = v),
      validator: (v) => v == null ? 'اختر فصيلة الدم' : null,
    ),
  ];

  List<Widget> _locationStep(Widget gap) => [
    StateDistrictPicker(
      initialStateId: _stateId,
      initialDistrictId: _districtId,
      onStateChanged: (v) => _stateId = v,
      onDistrictChanged: (v) => _districtId = v,
    ),
    gap,
    TextFormField(
      key: const Key('claim_locality'),
      controller: _locality,
      decoration: _dec('المنطقة أو الحي (اختياري)'),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const gap = SizedBox(height: 14);
    final fields = switch (_step) {
      0 => _accountStep(gap),
      1 => _profileStep(gap),
      _ => _locationStep(gap),
    };
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_step == 0) ...[
              Text(
                _prefill == null ? 'أكمل بياناتك لإنشاء حسابك' : claimTitle,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _prefill == null
                    ? 'لدينا سجل متبرع بهذا الرقم. أكمل بياناتك على خطوات قصيرة وتبرعاتك السابقة تبقى كما هي.'
                    : 'بياناتك محفوظة لدينا. اختر كلمة مرور وراجع ما تغيّر على خطوات قصيرة، وتبرعاتك السابقة تبقى كما هي.',
              ),
              gap,
            ],
            Row(
              children: [
                Text(
                  'الخطوة ${_step + 1} من ${_lastStep + 1}: ${_titles[_step]}',
                  style: theme.textTheme.labelLarge,
                ),
              ],
            ),
            const SizedBox(height: 6),
            LinearProgressIndicator(
              value: (_step + 1) / (_lastStep + 1),
              minHeight: 4,
              borderRadius: BorderRadius.circular(4),
            ),
            const SizedBox(height: 18),
            ...fields,
            const SizedBox(height: 22),
            Row(
              children: [
                if (_step > 0) ...[
                  Expanded(
                    child: MyButton(
                      title: 'السابق',
                      variant: MyButtonVariant.secondary,
                      onPressed: _back,
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  flex: 2,
                  child: MyButton(
                    title: _step < _lastStep ? 'التالي' : 'إكمال وتسجيل الدخول',
                    onPressed: _submit,
                    minWidth: double.infinity,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
