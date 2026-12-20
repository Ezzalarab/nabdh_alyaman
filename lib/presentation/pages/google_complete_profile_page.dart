import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fluttertoast/fluttertoast.dart';

import '../../core/auth/auth_identifier.dart';
import '../../core/error/failures.dart';
import '../../core/utils.dart';
import '../../di.dart' as di;
import '../../domain/entities/claim.dart';
import '../../domain/entities/google_sign_in.dart';
import '../../domain/repositories/auth_repo.dart';
import '../blocs/auth/auth_bloc.dart';
import '../blocs/auth/auth_event.dart';
import '../resources/assets_manager.dart';
import '../resources/color_manageer.dart';
import '../resources/constatns.dart';
import '../resources/strings_manager.dart';
import '../resources/values_manager.dart';
import '../widgets/common/loading.dart';
import '../widgets/common/my_stepper.dart' as my_stepper;
import '../widgets/forms/legal_consent_text.dart';
import '../widgets/forms/my_text_form_field.dart';
import '../widgets/registration/location_selection.dart';
import '../widgets/registration/location_step_fields.dart';
import '../widgets/registration/profile_step_fields.dart';
import '../widgets/registration/registration_gps.dart';
import '../widgets/registration/registration_validators.dart';
import '../widgets/registration/step_buttons.dart';
import 'claim_account_page.dart';

/// What Google does not give us: phone, blood type and area. The page under it
/// (sign in or sign up) listens to [AuthBloc] and opens the app when the new
/// session arrives.
class GoogleCompleteProfilePage extends StatefulWidget {
  const GoogleCompleteProfilePage({super.key, required this.draft});

  final GoogleProfileDraft draft;

  @override
  State<GoogleCompleteProfilePage> createState() =>
      _GoogleCompleteProfilePageState();
}

class _GoogleCompleteProfilePageState extends State<GoogleCompleteProfilePage> {
  static const _lastStep = 2;
  final _forms = List.generate(3, (_) => GlobalKey<FormState>());

  late final emailController = TextEditingController(text: widget.draft.email);
  late final nameController = TextEditingController(
    text: widget.draft.fullName ?? '',
  );
  final phoneController = TextEditingController();
  final areaController = TextEditingController();
  final _location = LocationSelection();
  final _gps = RegistrationGps();

  String? bloodType;
  int _step = 0;
  bool _busy = false;

  AuthRepo get _repo => di.gi<AuthRepo>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _location.loadStates());
  }

  @override
  void dispose() {
    emailController.dispose();
    nameController.dispose();
    phoneController.dispose();
    areaController.dispose();
    _location.dispose();
    super.dispose();
  }

  String? _stepError(int step) => switch (step) {
    0 => RegistrationValidators.phone(phoneController.text),
    1 =>
      RegistrationValidators.name(nameController.text) ??
          RegistrationValidators.bloodType(bloodType),
    _ =>
      _location.stateId == null || _location.districtId == null
          ? AppStrings.signUpStateCityValidator
          : RegistrationValidators.area(areaController.text),
  };

  void _error(String message) =>
      Utils.showFalureSnackBar(context: context, msg: message);

  /// Back to [step] with its fields marked.
  void _goBackTo(int step) {
    setState(() => _step = step);
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _forms[step].currentState?.validate(),
    );
  }

  Future<void> _next() async {
    if (_busy) return;
    if (!(_forms[_step].currentState?.validate() ?? false)) return;
    final invalid = _stepError(_step);
    if (invalid != null) {
      Fluttertoast.showToast(msg: invalid);
      return;
    }
    setState(() => _busy = true);
    try {
      switch (_step) {
        case 0:
          if (!await _phoneIsFree()) return;
        case 1:
          if (!await _serverAccepts('profile', {
            'fullName': nameController.text.trim(),
            'bloodType': bloodType,
          })) {
            return;
          }
        default:
          await _submit();
          return;
      }
      if (!mounted) return;
      if (_step == 1) unawaited(_gps.maybeAsk(context));
      setState(() => _step++);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// A number that already has an account (or a donor record to claim) is
  /// caught here rather than after the whole form is filled.
  Future<bool> _phoneIsFree() async {
    final phone = normalizeAuthIdentifier(phoneController.text);
    if (phone == null) return false;
    final res = await _repo.identify(identifier: phone);
    if (!mounted) return false;
    return res.fold(
      (failure) {
        // An older server has no identify; `complete` still checks the phone.
        if (failure is NotFoundFailure) return true;
        _error(getFailureMessage(failure));
        return false;
      },
      (result) {
        switch (result.next) {
          case IdentifyNext.register:
            return true;
          case IdentifyNext.login:
            _error(
              'رقم الهاتف مسجّل مسبقًا. ارجع وسجّل الدخول برقمك وكلمة المرور.',
            );
            return false;
          case IdentifyNext.claim:
            _openClaim(phone);
            return false;
        }
      },
    );
  }

  void _openClaim(String phone) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => ClaimAccountPage(initialIdentifier: phone),
    ),
  );

  Future<bool> _serverAccepts(String step, Map<String, dynamic> fields) async {
    final res = await _repo.checkRegisterStep(step, fields);
    if (!mounted) return false;
    return res.fold((failure) {
      _error(getFailureMessage(failure));
      return false;
    }, (_) => true);
  }

  Future<void> _submit() async {
    for (var i = 0; i <= _lastStep; i++) {
      final invalid = _stepError(i);
      if (invalid != null) {
        _goBackTo(i);
        Fluttertoast.showToast(msg: invalid);
        return;
      }
    }
    final phone = normalizeAuthIdentifier(phoneController.text)!;
    final bloc = context.read<AuthBloc>();
    final res = await _repo.completeGoogleProfile(
      GoogleProfileParams(
        registrationToken: widget.draft.registrationToken,
        phone: phone,
        fullName: nameController.text.trim(),
        bloodType: bloodType!,
        stateId: _location.stateId!,
        districtId: _location.districtId!,
        areaText: areaController.text.trim(),
        lat: _gps.lat,
        lon: _gps.lon,
      ),
    );
    if (!mounted) return;
    res.fold((failure) => _onSubmitFailure(failure, phone), (session) {
      bloc.add(AuthClaimCompleted(session));
    });
  }

  void _onSubmitFailure(Failure failure, String phone) {
    _error(getFailureMessage(failure));
    if (failure is FieldErrorsFailure) {
      final keys = failure.fields.keys;
      if (keys.any((k) => k == 'phone' || k == 'email')) {
        setState(() => _step = 0);
      } else if (keys.any((k) => k == 'fullName' || k == 'bloodType')) {
        setState(() => _step = 1);
      }
      return;
    }
    if (failure is ConflictFailure &&
        failure.apiCode == 'REGISTER_VERIFY_REQUIRED') {
      _openClaim(phone);
      return;
    }
    // The Google step has to be repeated from the start.
    final restart =
        (failure is ValidationFailure &&
            failure.apiCode == 'REGISTER_TOKEN_EXPIRED') ||
        (failure is ConflictFailure && failure.apiCode == 'GOOGLE_RETRY');
    if (restart) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ColorManager.primaryBg,
      appBar: AppBar(
        backgroundColor: ColorManager.primaryBg,
        title: const Text('أكمل بياناتك'),
        systemOverlayStyle: const SystemUiOverlayStyle(
          statusBarColor: ColorManager.primaryBg,
        ),
      ),
      body: BusyOverlay(
        busy: _busy,
        child: my_stepper.Stepper(
          svgPictureAsset: ImageAssets.bloodDrop,
          iconColor: Theme.of(context).primaryColor,
          elevation: AppSize.s0,
          type: my_stepper.StepperType.horizontal,
          currentStep: _step,
          steps: [
            _buildStep(0, AppStrings.signUpFirstStepTitle, _accountFields()),
            _buildStep(
              1,
              AppStrings.signUpSecondStepTitle,
              ProfileStepFields(
                nameController: nameController,
                bloodType: bloodType,
                onBloodTypeChanged: (v) => setState(() => bloodType = v),
              ),
            ),
            _buildStep(
              2,
              AppStrings.signUpThirdStepTitle,
              LocationStepFields(
                selection: _location,
                areaController: areaController,
              ),
            ),
          ],
          onStepContinue: () {},
          onStepCancel: () {
            if (_step > 0) setState(() => _step--);
          },
          // Only backwards: going forward is checked by the next button.
          onStepTapped: (i) {
            if (i < _step && !_busy) setState(() => _step = i);
          },
          controlsBuilder: (ctx, ctrl) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Column(
              children: [
                StepButtons(
                  step: _step,
                  lastStep: _lastStep,
                  onPrevious: () => setState(() => _step--),
                  onNext: _next,
                ),
                if (_step == _lastStep) const LegalConsentText(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  my_stepper.Step _buildStep(int index, String title, Widget content) {
    return my_stepper.Step(
      state: _step <= index
          ? my_stepper.StepState.editing
          : my_stepper.StepState.complete,
      isActive: _step >= index,
      title: Text(title),
      content: SizedBox(
        height: signUpStepHight,
        child: Form(key: _forms[index], child: content),
      ),
    );
  }

  Widget _accountFields() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        MyTextFormField(
          key: const Key('google_email'),
          hint: 'البريد الإلكتروني',
          controller: emailController,
          readOnly: true,
          suffixIcon: true,
          blurrBorderColor: ColorManager.lightGrey,
          focusBorderColor: ColorManager.lightSecondary,
          fillColor: ColorManager.white,
          icon: const Icon(Icons.verified, color: ColorManager.success),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 4),
          child: Text('بريد موثّق من جوجل', textAlign: TextAlign.center),
        ),
        const SizedBox(height: signUpSpaceBetweenFields),
        MyTextFormField(
          hint: AppStrings.signUpPhoneHint,
          controller: phoneController,
          validator: RegistrationValidators.phone,
          keyBoardType: TextInputType.number,
          suffixIcon: true,
          blurrBorderColor: ColorManager.lightGrey,
          focusBorderColor: ColorManager.lightSecondary,
          fillColor: ColorManager.white,
          icon: const Icon(Icons.phone_android),
        ),
      ],
    );
  }
}
