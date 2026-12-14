import 'dart:async';

import 'package:nabdh_alyaman/presentation/resources/theme_manager.dart';
import 'package:awesome_dialog/awesome_dialog.dart';
import 'package:email_validator/email_validator.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:geolocator/geolocator.dart';
import 'package:modal_progress_hud_nsn/modal_progress_hud_nsn.dart';

import '../../core/auth/auth_identifier.dart';
import '../../core/digits.dart';
import '../../core/error/failures.dart';
import '../../core/utils.dart';
import '../../core/locations/locations_loader.dart';
import '../../data/models/cached_location_row.dart';
import '../../di.dart' as di;
import '../../domain/entities/blood_types.dart';
import '../../domain/entities/claim.dart';
import '../../domain/entities/donor_registration_params.dart';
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

  String? bloodType;
  String? genderCode;
  int _step = 0;
  bool obscurePass = true;
  String lon = '', lat = '';

  List<CachedLocationState> _states = [];
  List<CachedLocationDistrict> _districts = [];
  int? _stateId;
  int? _districtId;

  static const _genders = [('MALE', 'ذكر'), ('FEMALE', 'أنثى')];

  late final IdentifyCubit _identify;

  @override
  void initState() {
    super.initState();
    _identify = di.gi<IdentifyCubit>();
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

  Future<void> _gpsDialog() async {
    await AwesomeDialog(
      context: context,
      dialogType: DialogType.noHeader,
      body: SizedBox(
        width: 300,
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.all(20),
              child: Text(
                'يُستحسن السماح بالوصول إلى موقعك التقريبي ليتمكّن المحتاجون القريبون من الوصول إليك.',
                textAlign: TextAlign.center,
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                MyButton(
                  title: 'سماح',
                  color: ColorManager.success,
                  minWidth: 100,
                  onPressed: () async {
                    Navigator.of(context).pop();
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
                  color: ColorManager.error,
                  minWidth: 100,
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ],
        ),
      ),
    ).show();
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

  Future<void> advance({int? to}) async {
    if (to != null) {
      setState(() => _step = to);
      return;
    }

    final f = formForStep();
    if (f == null || !f.validate()) return;

    if (_step == 2) {
      if (_stateId == null || _districtId == null) {
        Fluttertoast.showToast(msg: AppStrings.signUpStateCityValidator);
        return;
      }
      await _finalize();
      return;
    }

    if (_step == 0) {
      // قبل أي خطوة أخرى: هل الهاتف/البريد مسجّل أو قابل للاستعادة؟
      await _identifyThenAdvance();
      return;
    }

    if (_step == 1) unawaited(_gpsDialog());
    setState(() => _step++);
  }

  Future<void> _identifyThenAdvance() async {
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
    // تسجيل جديد (أو خادم قديم بلا identify): نتابع.
    if (mounted) setState(() => _step++);
  }

  Future<void> _finalize() async {
    final phoneNorm = normalizeAuthIdentifier(phoneController.text);
    if (phoneNorm == null || phoneNorm.contains('@')) {
      Fluttertoast.showToast(msg: 'رقم الهاتف غير صالح للتسجيل');
      return;
    }
    if (bloodType == null ||
        genderCode == null ||
        _stateId == null ||
        _districtId == null) {
      Fluttertoast.showToast(msg: AppStrings.signUpStateCityValidator);
      return;
    }
    final emailTrim = emailController.text.trim();
    if (emailTrim.isEmpty || !EmailValidator.validate(emailTrim)) {
      Fluttertoast.showToast(msg: AppStrings.signUpEmailValidator);
      return;
    }
    context.read<AuthBloc>().add(
      AuthRegisterDonorSubmitted(
        DonorRegistrationParams(
          fullName: nameController.text.trim(),
          phone: phoneNorm,
          password: passwordController.text,
          bloodType: bloodType!,
          gender: genderCode!,
          email: emailTrim,
          stateId: _stateId!,
          districtId: _districtId!,
          locationId: _districtId!,
          lat: lat.isEmpty ? null : double.tryParse(lat),
          lon: lon.isEmpty ? null : double.tryParse(lon),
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
                state is AuthLoading || _identify.state is IdentifyLoading,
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
                              color: ColorManager.grey1,
                              titleStyle: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(color: ColorManager.primary),
                              onPressed: () => setState(() => _step--),
                              icon: const Icon(
                                Icons.arrow_back_ios,
                                color: ColorManager.primary,
                              ),
                              isPrefexIcon: true,
                            ),
                          ),
                        if (_step > 0) const SizedBox(width: 12),
                        Expanded(
                          flex: _step > 0 ? 2 : 1,
                          child: MyButton(
                            title: _step == 2
                                ? AppStrings.signUpCreateButton
                                : AppStrings.signUpNextButton,
                            color: Theme.of(context).primaryColor,
                            titleStyle: Theme.of(context).textTheme.titleLarge,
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
                              child: Text(
                                AppStrings.signUpSignInLink,
                                style: const TextStyle(
                                  color: ColorManager.link,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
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
                          child: Text(
                            AppStrings.signUpAsCenterLink,
                            style: TextStyle(
                              color: ColorManager.link,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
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
                validator: (v) {
                  final trimmed = v?.trim() ?? '';
                  if (trimmed.isEmpty) return 'أدخل البريد الإلكتروني';
                  return EmailValidator.validate(trimmed)
                      ? null
                      : AppStrings.signUpEmailValidator;
                },
                keyBoardType: TextInputType.emailAddress,
                suffixIcon: true,
                blurrBorderColor: ColorManager.lightGrey,
                focusBorderColor: ColorManager.lightSecondary,
                fillColor: ColorManager.white,
                icon: const Icon(Icons.email),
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
              const SizedBox(height: signUpSpaceBetweenFields),
              DropdownButtonFormField<String>(
      borderRadius: kDropdownRadius,
      elevation: 3,
      menuMaxHeight: 320,
      icon: const Icon(Icons.keyboard_arrow_down_rounded),
                // ignore: deprecated_member_use
                value: genderCode,
                hint: const Text('الجنس'),
                validator: (v) => v == null ? 'اختر الجنس' : null,
                items: _genders
                    .map(
                      (g) => DropdownMenuItem(value: g.$1, child: Text(g.$2)),
                    )
                    .toList(),
                onChanged: (v) => setState(() => genderCode = v),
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
              const SizedBox(height: signUpSpaceBetweenFields),
            ],
          ),
        ),
      ),
    );
  }

  String? _phoneValidator(String? v) {
    const pattern = r'^\+?7[0|1|3|7|8][0-9]{7}$';
    return RegExp(pattern).hasMatch(toAsciiDigits((v ?? '').trim()))
        ? null
        : AppStrings.signUpPhoneValidator;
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
