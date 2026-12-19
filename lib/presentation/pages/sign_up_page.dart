import 'dart:async';

import 'package:nabdh_alyaman/presentation/resources/theme_manager.dart';
import 'package:email_validator/email_validator.dart';
import 'package:flutter/material.dart';
import '../../core/phone.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:geolocator/geolocator.dart';
import 'package:modal_progress_hud_nsn/modal_progress_hud_nsn.dart';

import '../../core/auth/auth_identifier.dart';
import '../../core/error/failures.dart';
import '../../core/utils.dart';
import '../../core/locations/locations_loader.dart';
import '../../data/models/cached_location_row.dart';
import '../../di.dart' as di;
import '../../domain/entities/blood_types.dart';
import '../../domain/entities/claim.dart';
import '../../domain/entities/donor_registration_params.dart';
import '../../domain/repositories/auth_repo.dart';
import '../auth/auth_navigation.dart';
import '../blocs/auth/auth_bloc.dart';
import '../blocs/auth/auth_event.dart';
import '../blocs/auth/auth_state.dart';
import '../blocs/identify/identify_cubit.dart';
import '../resources/assets_manager.dart';
import '../resources/color_manageer.dart';
import '../resources/constatns.dart';
import '../resources/strings_manager.dart';
import '../resources/values_manager.dart';
import '../widgets/common/loading_widget.dart';
import '../widgets/common/my_stepper.dart' as my_stepper;
import '../widgets/forms/legal_consent_text.dart';
import '../widgets/forms/my_button.dart';
import '../widgets/forms/my_dropdown_button_form_field.dart';
import '../widgets/forms/my_text_form_field.dart';
import 'claim_account_page.dart';
import 'email_change/email_change_request_page.dart';
import 'sign_in_page.dart';
import 'sing_up_center_page.dart';

class SignUpPage extends StatefulWidget {
  const SignUpPage({super.key, this.initialIdentifier});

  /// هاتف أو بريد أُدخل في الدخول وتبيّن أنه غير مسجّل؛ يُعبّأ مسبقًا.
  final String? initialIdentifier;
  static const String routeName = '/sign-up';

  @override
  State<SignUpPage> createState() => _SignUpPageState();
}

class _SignUpPageState extends State<SignUpPage> {
  final _firstForm = GlobalKey<FormState>();
  final _secondForm = GlobalKey<FormState>();
  final _thirdForm = GlobalKey<FormState>();

  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final nameController = TextEditingController();
  final phoneController = TextEditingController();
  final areaController = TextEditingController();

  String? bloodType;
  int _step = 0;
  bool _busy = false;
  bool obscurePass = true;
  String lon = '', lat = '';

  List<CachedLocationState> _states = [];
  List<CachedLocationDistrict> _districts = [];
  int? _stateId;
  int? _districtId;

  late final IdentifyCubit _identify;

  @override
  void initState() {
    super.initState();
    _identify = di.gi<IdentifyCubit>();
    // The loading overlay reads this cubit, so rebuild when it changes.
    _identify.stream.listen((_) {
      if (mounted) setState(() {});
    });
    final initial = widget.initialIdentifier?.trim();
    if (initial != null && initial.isNotEmpty) {
      if (initial.contains('@')) {
        emailController.text = initial;
      } else {
        // 967771234567 → 771234567 (صيغة الحقل).
        phoneController.text = initial.startsWith('967')
            ? initial.substring(3)
            : initial;
      }
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadStates());
  }

  Future<void> _loadStates() async {
    try {
      final rows = await di.gi<LocationsLoader>().loadStates();
      if (mounted) setState(() => _states = rows);
    } catch (_) {
      Fluttertoast.showToast(msg: 'تعذّر تحميل المحافظات');
    }
  }

  Future<void> _onState(int? id) async {
    setState(() {
      _stateId = id;
      _districtId = null;
      _districts = [];
    });
    if (id == null) return;
    try {
      final list = await di.gi<LocationsLoader>().loadDistricts(id);
      // Ignore a late reply for a governorate the user has since left.
      if (mounted && id == _stateId) setState(() => _districts = list);
    } catch (_) {
      if (id != _stateId) return;
      Fluttertoast.showToast(msg: 'تعذّر تحميل المديريات');
    }
  }

  /// Asks for the location only when it was never granted: a user who already
  /// allowed it is not asked again, we just read it.
  Future<void> _maybeAskLocation() async {
    try {
      final permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.whileInUse ||
          permission == LocationPermission.always) {
        await checkGps();
        return;
      }
      if (permission == LocationPermission.deniedForever) return;
    } catch (_) {
      return;
    }
    if (!mounted) return;
    await _gpsDialog();
  }

  Future<void> _gpsDialog() async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        content: const Text(
          'يُستحسن السماح بالوصول إلى موقعك التقريبي ليتمكّن المحتاجون القريبون من الوصول إليك.',
          textAlign: TextAlign.center,
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actionsAlignment: MainAxisAlignment.spaceEvenly,
        actions: [
          MyButton(
            title: 'سماح',
            minWidth: 100,
            onPressed: () async {
              Navigator.of(dialogContext).pop();
              try {
                await checkGps();
              } catch (_) {
                Fluttertoast.showToast(
                  msg: 'تعذّر تحديد موقعك، يمكنك المتابعة بدونه',
                );
              }
            },
          ),
          MyButton(
            title: 'رفض',
            variant: MyButtonVariant.secondary,
            minWidth: 100,
            onPressed: () => Navigator.pop(dialogContext),
          ),
        ],
      ),
    );
  }

  Future<void> checkGps() async {
    LocationPermission permission;
    if (await Geolocator.isLocationServiceEnabled()) {
      permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission != LocationPermission.denied &&
          permission != LocationPermission.deniedForever) {
        await getLocation();
      }
    }
  }

  Future<void> getLocation() async {
    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
    );
    lon = position.longitude.toString();
    lat = position.latitude.toString();
  }

  FormState? formForStep() => _step == 0
      ? _firstForm.currentState
      : _step == 1
      ? _secondForm.currentState
      : _thirdForm.currentState;

  /// Pure check of a step's fields, so a step that is not on screen can be
  /// verified too (the step bar lets the user jump ahead).
  String? _stepError(int step) {
    switch (step) {
      case 0:
        return _phoneValidator(phoneController.text) ??
            _emailValidator(emailController.text) ??
            _passValidator(passwordController.text);
      case 1:
        return _nameValidator(nameController.text) ??
            _bloodValidator(bloodType);
      default:
        if (_stateId == null || _districtId == null) {
          return AppStrings.signUpStateCityValidator;
        }
        return _areaValidator(areaController.text);
    }
  }

  Map<String, dynamic> _stepFields(int step) => switch (step) {
    0 => {
      'phone': normalizeAuthIdentifier(phoneController.text),
      'email': emailController.text.trim(),
      'password': passwordController.text,
    },
    1 => {'fullName': nameController.text.trim(), 'bloodType': bloodType},
    _ => {
      'stateId': _stateId,
      'districtId': _districtId,
      'areaText': areaController.text.trim(),
    },
  };

  static const _stepNames = ['account', 'profile', 'location'];

  /// Asks the server to validate one step. Shows the server's message and
  /// returns false when it rejects it; an older server counts as valid.
  Future<bool> _serverCheck(int step) async {
    final res = await di.gi<AuthRepo>().checkRegisterStep(
      _stepNames[step],
      _stepFields(step),
    );
    if (!mounted) return false;
    return res.fold((failure) {
      if (failure is ConflictFailure && failure.isAccountClaimable) {
        return true; // handled by the identify step
      }
      if (failure is NetworkFailure ||
          failure is OffLineFailure ||
          failure is ServerFailure) {
        Fluttertoast.showToast(msg: getFailureMessage(failure));
        return false;
      }
      Utils.showFalureSnackBar(
        context: context,
        msg: getFailureMessage(failure),
      );
      return false;
    }, (_) => true);
  }

  Future<bool> _checkAll(int upTo) async {
    setState(() => _busy = true);
    try {
      for (var i = 0; i < upTo; i++) {
        if (!await _serverCheck(i)) {
          if (mounted) setState(() => _step = i);
          return false;
        }
      }
      return true;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> advance({int? to}) async {
    if (to != null) {
      if (to <= _step) {
        setState(() => _step = to);
        return;
      }
      // Going forward through the step bar: every step passed must be valid.
      for (var i = 0; i < to; i++) {
        final err = _stepError(i);
        if (err != null) {
          setState(() => _step = i);
          WidgetsBinding.instance.addPostFrameCallback(
            (_) => formForStep()?.validate(),
          );
          Fluttertoast.showToast(msg: err);
          return;
        }
      }
      if (_step != 0 && !await _checkAll(to)) return;
      if (_step == 0) {
        await _identifyThenAdvance(target: to);
        return;
      }
      if (_step == 1 && to == 2) unawaited(_maybeAskLocation());
      setState(() => _step = to);
      return;
    }

    final f = formForStep();
    if (f == null || !f.validate()) return;

    if (_step == 2) {
      final err = _stepError(2);
      if (err != null) {
        Fluttertoast.showToast(msg: err);
        return;
      }
      setState(() => _busy = true);
      final ok = await _serverCheck(2);
      if (mounted) setState(() => _busy = false);
      if (!ok) return;
      await _finalize();
      return;
    }

    if (_step == 0) {
      // قبل أي خطوة أخرى: هل الهاتف/البريد مسجّل أو قابل للاستعادة؟
      await _identifyThenAdvance();
      return;
    }

    setState(() => _busy = true);
    final ok = await _serverCheck(_step);
    if (mounted) setState(() => _busy = false);
    if (!ok || !mounted) return;
    if (_step == 1) unawaited(_maybeAskLocation());
    setState(() => _step++);
  }

  Future<void> _identifyThenAdvance({int? target}) async {
    final id = normalizeAuthIdentifier(phoneController.text);
    if (id == null) return;
    await _identify.identify(phoneController.text);
    final s = _identify.state;
    _identify.reset();
    if (!mounted) return;
    if (s is IdentifyDone) {
      switch (s.result.next) {
        case IdentifyNext.register:
          break;
        case IdentifyNext.login:
          Utils.showSnackBar(
            context: context,
            msg: 'هذا الرقم مسجّل لدينا، أدخل كلمة المرور لتسجيل الدخول',
          );
          await Navigator.of(context).pushReplacement(
            MaterialPageRoute<void>(
              builder: (_) => SignInPage(initialIdentifier: s.identifier),
            ),
          );
          return;
        case IdentifyNext.claim:
          await Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => ClaimAccountPage(initialIdentifier: s.identifier),
            ),
          );
          return;
      }
    } else if (s is IdentifyFailed && !s.legacyServer) {
      Utils.showFalureSnackBar(
        context: context,
        msg: getFailureMessage(s.failure),
      );
      return;
    }
    // تسجيل جديد (أو خادم قديم بلا identify): نتحقق من الخطوة ثم نتابع.
    setState(() => _busy = true);
    final ok = await _serverCheck(0);
    if (mounted) setState(() => _busy = false);
    if (!ok) return;
    if (mounted) setState(() => _step = target ?? _step + 1);
  }

  Future<void> _finalize() async {
    final phoneNorm = normalizeAuthIdentifier(phoneController.text);
    if (phoneNorm == null || phoneNorm.contains('@')) {
      Fluttertoast.showToast(msg: 'رقم الهاتف غير صالح للتسجيل');
      return;
    }
    for (var i = 0; i < 3; i++) {
      final err = _stepError(i);
      if (err != null) {
        setState(() => _step = i);
        Fluttertoast.showToast(msg: err);
        return;
      }
    }
    final emailTrim = emailController.text.trim();
    if (emailTrim.isEmpty || !EmailValidator.validate(emailTrim)) {
      Fluttertoast.showToast(msg: AppStrings.signUpEmailValidator);
      return;
    }
    final params = DonorRegistrationParams(
      fullName: nameController.text.trim(),
      phone: phoneNorm,
      password: passwordController.text,
      bloodType: bloodType!,
      areaText: areaController.text.trim(),
      email: emailTrim,
      stateId: _stateId!,
      districtId: _districtId!,
      locationId: _districtId!,
      lat: lat.isEmpty ? null : double.tryParse(lat),
      lon: lon.isEmpty ? null : double.tryParse(lon),
    );
    final repo = di.gi<AuthRepo>();
    final bloc = context.read<AuthBloc>();

    // The data is saved at once; the email is confirmed later, from the app.
    // The server answers REGISTER_VERIFY_REQUIRED (or an older one 404) when
    // the code has to come first.
    setState(() => _busy = true);
    final saved = await repo.registerDonor(params, unverified: true);
    if (!mounted) return;
    final needsCodeFirst = saved.fold<bool>(
      (failure) {
        if (failure is NotFoundFailure ||
            (failure is ConflictFailure &&
                failure.apiCode == 'REGISTER_VERIFY_REQUIRED')) {
          return true;
        }
        setState(() => _busy = false);
        Utils.showFalureSnackBar(
          context: context,
          msg: getFailureMessage(failure),
        );
        return false;
      },
      (session) {
        setState(() => _busy = false);
        bloc.add(AuthClaimCompleted(session));
        return false;
      },
    );
    if (!needsCodeFirst) return;
    final started = await repo.startRegistration(
      phone: phoneNorm,
      email: emailTrim,
      password: params.password,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    final needsCode = started.fold<bool?>((failure) {
      if (failure is ConflictFailure && failure.isAccountClaimable) {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => ClaimAccountPage(initialIdentifier: phoneNorm),
          ),
        );
        return null;
      }
      Utils.showFalureSnackBar(
        context: context,
        msg: getFailureMessage(failure),
      );
      return null;
    }, (v) => v);
    if (needsCode == null) return;
    if (!needsCode) {
      // Older server without the verification step.
      bloc.add(AuthRegisterDonorSubmitted(params));
      return;
    }
    final token = await _askForCode(
      phone: phoneNorm,
      email: emailTrim,
      password: params.password,
    );
    if (token == null || !mounted) return;
    bloc.add(AuthRegisterDonorSubmitted(params, registrationToken: token));
  }

  /// Dialog that takes the code emailed to the user; returns the
  /// registration token once the server accepts it, or null if cancelled.
  Future<String?> _askForCode({
    required String phone,
    required String email,
    required String password,
  }) {
    final repo = di.gi<AuthRepo>();
    final codeCtl = TextEditingController();
    String? error;
    var busy = false;
    return showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('تأكيد البريد الإلكتروني'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'أرسلنا رمزًا إلى $email. أدخله لإنشاء حسابك.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('register_code_field'),
                controller: codeCtl,
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                maxLength: 8,
                decoration: InputDecoration(
                  hintText: 'الرمز',
                  errorText: error,
                  counterText: '',
                ),
              ),
              TextButton(
                onPressed: busy
                    ? null
                    : () async {
                        final res = await repo.startRegistration(
                          phone: phone,
                          email: email,
                          password: password,
                        );
                        setLocal(
                          () =>
                              error = res.fold(getFailureMessage, (_) => null),
                        );
                        if (res.isRight()) {
                          Fluttertoast.showToast(msg: 'أُعيد إرسال الرمز');
                        }
                      },
                child: const Text('إعادة إرسال الرمز'),
              ),
            ],
          ),
          actionsAlignment: MainAxisAlignment.spaceEvenly,
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: busy
                  ? null
                  : () async {
                      if (codeCtl.text.trim().length < 4) {
                        setLocal(() => error = 'أدخل الرمز كاملًا');
                        return;
                      }
                      setLocal(() {
                        busy = true;
                        error = null;
                      });
                      final res = await repo.verifyRegistration(
                        phone: phone,
                        email: email,
                        code: codeCtl.text,
                      );
                      if (!ctx.mounted) return;
                      res.fold(
                        (f) => setLocal(() {
                          busy = false;
                          error = getFailureMessage(f);
                        }),
                        (token) => Navigator.pop(ctx, token),
                      );
                    },
              child: const Text('تأكيد وإنشاء الحساب'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    nameController.dispose();
    phoneController.dispose();
    areaController.dispose();
    _identify.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ColorManager.primaryBg,
      appBar: AppBar(
        backgroundColor: ColorManager.primaryBg,
        title: const Text(AppStrings.signUpAppBarTitle),
        systemOverlayStyle: const SystemUiOverlayStyle(
          statusBarColor: ColorManager.primaryBg,
        ),
      ),
      body: BlocConsumer<AuthBloc, AuthState>(
        listener: (context, state) {
          if (state is AuthAuthenticated || state is AuthNeedsEmailCompletion) {
            Utils.showSuccessSnackBar(
              context: context,
              msg: AppStrings.signUpSuccessMessage,
            );
            listenForRegisterSuccess(context, state);
          } else if (state is AuthClaimRequired) {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) =>
                    ClaimAccountPage(initialIdentifier: state.identifier),
              ),
            );
          } else if (state is AuthFailure) {
            Utils.showFalureSnackBar(context: context, msg: state.message);
          }
        },
        builder: (context, state) {
          return ModalProgressHUD(
            inAsyncCall:
                _busy ||
                state is AuthLoading ||
                _identify.state is IdentifyLoading,
            progressIndicator: const LoadingWidget(),
            child: my_stepper.Stepper(
              svgPictureAsset: ImageAssets.bloodDrop,
              iconColor: Theme.of(context).primaryColor,
              elevation: AppSize.s0,
              type: my_stepper.StepperType.horizontal,
              currentStep: _step,
              steps: [_stepOne(), _stepTwo(), _stepThree()],
              onStepContinue: () {},
              onStepCancel: () {
                if (_step > 0) setState(() => _step--);
              },
              onStepTapped: (i) => advance(to: i),
              controlsBuilder: (ctx, ctrl) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Column(
                  children: [
                    Row(
                      children: [
                        if (_step > 0)
                          Expanded(
                            child: MyButton(
                              title: AppStrings.signUpPreviousButton,
                              onPressed: () => setState(() => _step--),
                              icon: Icons.arrow_back_ios,
                              variant: MyButtonVariant.secondary,
                            ),
                          ),
                        if (_step > 0) const SizedBox(width: 12),
                        Expanded(
                          flex: _step > 0 ? 2 : 1,
                          child: MyButton(
                            title: _step == 2
                                ? AppStrings.signUpCreateButton
                                : AppStrings.signUpNextButton,
                            onPressed: () => advance(),
                          ),
                        ),
                      ],
                    ),
                    if (_step == 2) const LegalConsentText(),
                    if (_step == 0) ...[
                      Center(
                        child: Wrap(
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              AppStrings.signUpAlreadyHaveAccount,
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                            TextButton(
                              style: TextButton.styleFrom(
                                padding: EdgeInsets.zero,
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              onPressed: () => Navigator.push(
                                context,
                                MaterialPageRoute<void>(
                                  builder: (_) => const SignInPage(),
                                ),
                              ),
                              child: const Text(AppStrings.signUpSignInLink),
                            ),
                          ],
                        ),
                      ),
                      Align(
                        alignment: Alignment.center,
                        child: TextButton(
                          key: const Key('open_email_change_request_signup'),
                          onPressed: () => Navigator.push<void>(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) => EmailChangeRequestPage(
                                initialPhone: phoneController.text.trim(),
                              ),
                            ),
                          ),
                          child: const Text('طلب تغيير البريد'),
                        ),
                      ),
                      Align(
                        alignment: Alignment.center,
                        child: TextButton(
                          onPressed: () => Navigator.pushReplacement(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) => const SignUpCenter(),
                            ),
                          ),
                          child: const Text(AppStrings.signUpAsCenterLink),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  my_stepper.Step _stepOne() {
    return my_stepper.Step(
      state: _step <= 0
          ? my_stepper.StepState.editing
          : my_stepper.StepState.complete,
      isActive: _step >= 0,
      title: Text(AppStrings.signUpFirstStepTitle),
      content: SizedBox(
        height: signUpStepHight,
        child: Form(
          key: _firstForm,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              MyTextFormField(
                hint: AppStrings.signUpPhoneHint,
                controller: phoneController,
                validator: _phoneValidator,
                keyBoardType: TextInputType.number,
                suffixIcon: true,
                blurrBorderColor: ColorManager.lightGrey,
                focusBorderColor: ColorManager.lightSecondary,
                fillColor: ColorManager.white,
                icon: const Icon(Icons.phone_android),
              ),
              const SizedBox(height: signUpSpaceBetweenFields),
              MyTextFormField(
                hint: 'البريد الإلكتروني',
                controller: emailController,
                validator: _emailValidator,
                keyBoardType: TextInputType.emailAddress,
                suffixIcon: true,
                blurrBorderColor: ColorManager.lightGrey,
                focusBorderColor: ColorManager.lightSecondary,
                fillColor: ColorManager.white,
                icon: const Icon(Icons.email),
              ),
              const SizedBox(height: signUpSpaceBetweenFields),
              MyTextFormField(
                hint: AppStrings.signUpPasswordHint,
                controller: passwordController,
                isPassword: obscurePass,
                validator: _passValidator,
                suffixIcon: true,
                blurrBorderColor: ColorManager.lightGrey,
                focusBorderColor: ColorManager.lightSecondary,
                fillColor: ColorManager.white,
                icon: IconButton(
                  icon: Icon(
                    obscurePass
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                  onPressed: () => setState(() => obscurePass = !obscurePass),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  my_stepper.Step _stepTwo() {
    return my_stepper.Step(
      state: _step <= 1
          ? my_stepper.StepState.editing
          : my_stepper.StepState.complete,
      isActive: _step >= 1,
      title: Text(AppStrings.signUpSecondStepTitle),
      content: SizedBox(
        height: signUpStepHight,
        child: Form(
          key: _secondForm,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              MyTextFormField(
                hint: AppStrings.signUpNameHint,
                controller: nameController,
                validator: _nameValidator,
                suffixIcon: false,
                blurrBorderColor: ColorManager.lightGrey,
                focusBorderColor: ColorManager.lightSecondary,
                fillColor: ColorManager.white,
                icon: const Icon(Icons.person, color: ColorManager.secondary),
              ),
              const SizedBox(height: signUpSpaceBetweenFields),
              MyDropdownButtonFormField(
                hint: AppStrings.signUpBloodTypeHint,
                validator: _bloodValidator,
                // ignore: deprecated_member_use
                value: bloodType,
                items: BloodTypes.bloodTypes,
                blurrBorderColor: ColorManager.lightGrey,
                focusBorderColor: ColorManager.lightSecondary,
                fillColor: ColorManager.white,
                icon: const Icon(Icons.bloodtype_outlined),
                onChange: (v) => setState(() => bloodType = v),
              ),
            ],
          ),
        ),
      ),
    );
  }

  my_stepper.Step _stepThree() {
    return my_stepper.Step(
      state: _step <= 2
          ? my_stepper.StepState.editing
          : my_stepper.StepState.complete,
      isActive: _step >= 2,
      title: Text(AppStrings.signUpThirdStepTitle),
      content: SizedBox(
        height: signUpStepHight,
        child: Form(
          key: _thirdForm,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              DropdownButtonFormField<int>(
                // Items grow with the text size instead of clipping it.
                itemHeight: null,
                borderRadius: kDropdownRadius,
                elevation: 3,
                menuMaxHeight: 320,
                icon: const Icon(Icons.keyboard_arrow_down_rounded),
                // ignore: deprecated_member_use
                value: _stateId,
                hint: const Text('المحافظة'),
                items: _states
                    .map(
                      (s) => DropdownMenuItem(
                        value: s.stateId,
                        child: Text(s.nameAr, overflow: TextOverflow.ellipsis),
                      ),
                    )
                    .toList(),
                onChanged: _onState,
                validator: (v) =>
                    v == null ? AppStrings.signUpStateCityValidator : null,
              ),
              const SizedBox(height: signUpSpaceBetweenFields),
              DropdownButtonFormField<int>(
                // Items grow with the text size instead of clipping it.
                itemHeight: null,
                borderRadius: kDropdownRadius,
                elevation: 3,
                menuMaxHeight: 320,
                icon: const Icon(Icons.keyboard_arrow_down_rounded),
                // ignore: deprecated_member_use
                value: _districtId,
                hint: const Text('المديرية'),
                items: _districts
                    .where((d) => d.stateId == _stateId)
                    .map(
                      (d) => DropdownMenuItem(
                        value: d.districtId,
                        child: Text(d.nameAr, overflow: TextOverflow.ellipsis),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setState(() => _districtId = v),
                validator: (v) =>
                    v == null ? AppStrings.signUpStateCityValidator : null,
              ),
              const SizedBox(height: signUpSpaceBetweenFields),
              MyTextFormField(
                hint: 'المنطقة أو الحي (اختياري)',
                controller: areaController,
                validator: _areaValidator,
                suffixIcon: false,
                blurrBorderColor: ColorManager.lightGrey,
                focusBorderColor: ColorManager.lightSecondary,
                fillColor: ColorManager.white,
                icon: const Icon(Icons.place_outlined),
              ),
              const SizedBox(height: signUpSpaceBetweenFields),
            ],
          ),
        ),
      ),
    );
  }

  String? _phoneValidator(String? v) {
    return isYemenPhone(v) ? null : AppStrings.signUpPhoneValidator;
  }

  String? _emailValidator(String? v) {
    final trimmed = v?.trim() ?? '';
    if (trimmed.isEmpty) return 'أدخل البريد الإلكتروني';
    return EmailValidator.validate(trimmed)
        ? null
        : AppStrings.signUpEmailValidator;
  }

  String? _areaValidator(String? v) {
    final t = (v ?? '').trim();
    if (t.length > 80) return 'المنطقة طويلة (80 حرفًا كحد أقصى)';
    return null;
  }

  String? _passValidator(String? v) =>
      (v == null || v.length < minCharsOfPassword)
      ? AppStrings.firebasePasswordValidatorError
      : null;

  String? _nameValidator(String? v) =>
      ((v ?? '').trim().length < minCharsOfName)
      ? AppStrings.signUpNameValidator
      : null;

  String? _bloodValidator(String? v) =>
      v == null ? AppStrings.signUpBloodTypeValidator : null;
}
