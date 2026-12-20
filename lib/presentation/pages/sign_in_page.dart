import 'package:email_validator/email_validator.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/error/failures.dart';
import '../../core/digits.dart';
import '../../core/extensions/extension.dart';
import '../../core/utils.dart';
import '../../di.dart' as di;
import '../auth/auth_navigation.dart';
import '../blocs/auth/auth_bloc.dart';
import '../blocs/auth/auth_event.dart';
import '../blocs/auth/auth_state.dart';
import '../blocs/identify/identify_cubit.dart';
import '../../domain/entities/claim.dart';
import '../resources/assets_manager.dart';
import '../resources/color_manageer.dart';
import '../resources/constatns.dart';
import '../resources/strings_manager.dart';
import '../resources/values_manager.dart';
import '../widgets/forms/google_sign_in_button.dart';
import '../widgets/forms/my_button.dart';
import '../widgets/forms/my_text_form_field.dart';
import 'claim_account_page.dart';
import 'email_change/email_change_request_page.dart';
import 'forgot_password_page.dart';
import 'google_complete_profile_page.dart';
import 'home_page.dart';
import 'sign_up_page.dart';
import '../widgets/common/loading.dart';

class SignInPage extends StatefulWidget {
  const SignInPage({super.key, this.initialIdentifier});

  /// معرّف معروف مسبقًا (هاتف أو بريد) يُعرف أنه مسجّل: نذهب لكلمة المرور.
  final String? initialIdentifier;
  static const String routeName = '/sign-in';

  @override
  State<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends State<SignInPage> {
  final GlobalKey<FormState> _formState = GlobalKey<FormState>();
  final GlobalKey<FormState> _idFormState = GlobalKey<FormState>();
  final TextEditingController identifierController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  bool isPasswordVisible = true;

  /// الخطوة الأولى: الهاتف/البريد. بعد أن يؤكد الخادم أنه حساب مسجّل تظهر كلمة المرور.
  bool _showPassword = false;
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
      identifierController.text = initial;
      _showPassword = true;
    }
  }

  @override
  void dispose() {
    identifierController.dispose();
    passwordController.dispose();
    _identify.close();
    super.dispose();
  }

  String? identifierValidator(String? value) {
    // Arabic keyboards type ٧٧٧…; the server and the checks expect 0-9.
    final str = toAsciiDigits(value?.trim() ?? '');
    if (str.isEmpty) return AppStrings.signInEmailValidatorError;
    final isPhone = str.isValidPhone;
    if (EmailValidator.validate(str) || isPhone) return null;
    return AppStrings.signInEmailValidatorError;
  }

  String? passwordValidator(String? value) {
    if (value == null || value.length < minCharsOfPassword) {
      return AppStrings.firebasePasswordValidatorError;
    }
    return null;
  }

  void _togglePassword() {
    setState(() => isPasswordVisible = !isPasswordVisible);
  }

  void _leaveSignIn(BuildContext context) {
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const HomePage()),
    );
  }

  void _continue() {
    FocusScope.of(context).unfocus();
    if (_idFormState.currentState?.validate() ?? false) {
      _identify.identify(identifierController.text);
    }
  }

  void _editIdentifier() {
    passwordController.clear();
    setState(() => _showPassword = false);
  }

  void _onIdentify(BuildContext context, IdentifyState state) {
    switch (state) {
      case IdentifyDone(:final identifier, :final result):
        _identify.reset();
        switch (result.next) {
          case IdentifyNext.login:
            setState(() => _showPassword = true);
          case IdentifyNext.claim:
            _openClaim(identifier);
          case IdentifyNext.register:
            Utils.showSnackBar(
              context: context,
              msg: 'لا يوجد حساب بهذا المعرّف، أكمل بياناتك لإنشاء حساب جديد',
            );
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => SignUpPage(initialIdentifier: identifier),
              ),
            );
        }
      case IdentifyFailed(:final failure, :final legacyServer):
        _identify.reset();
        if (legacyServer) {
          // خادم قديم بلا identify: المسار السابق (كلمة المرور ثم التوجيه عند الرفض).
          setState(() => _showPassword = true);
        } else {
          Utils.showFalureSnackBar(
            context: context,
            msg: getFailureMessage(failure),
          );
        }
      default:
    }
  }

  void _submitLogin() {
    FocusScope.of(context).unfocus();
    if ((_idFormState.currentState?.validate() ?? false) &&
        (_formState.currentState?.validate() ?? false)) {
      context.read<AuthBloc>().add(
        AuthLoginSubmitted(
          identifier: toAsciiDigits(identifierController.text.trim()),
          password: passwordController.text,
        ),
      );
    }
  }

  void _openForgotPassword() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const ForgotPasswordPage()));
  }

  void _openClaim([String? identifier]) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ClaimAccountPage(initialIdentifier: identifier),
      ),
    );
  }

  void _moveToSignUp() {
    Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => const SignUpPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ColorManager.primaryBg,
      appBar: AppBar(
        title: const Text(AppStrings.signInAppBarTitle),
        elevation: AppSize.s0,
        backgroundColor: ColorManager.primaryBg,
        systemOverlayStyle: const SystemUiOverlayStyle(
          statusBarColor: ColorManager.primaryBg,
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => _leaveSignIn(context),
        ),
      ),
      body: GestureDetector(
        onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
        child: BlocListener<IdentifyCubit, IdentifyState>(
          bloc: _identify,
          listener: _onIdentify,
          child: BlocConsumer<AuthBloc, AuthState>(
            listener: (context, state) {
              if (state is AuthAuthenticated ||
                  state is AuthNeedsEmailCompletion) {
                Utils.showSuccessSnackBar(
                  context: context,
                  msg: AppStrings.signInSuccessMessage,
                );
                listenForAuthNavigation(context, state);
              } else if (state is AuthNeedsGoogleProfile) {
                // Sign up may be on top: only the visible page opens it.
                if (ModalRoute.of(context)?.isCurrent ?? true) {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          GoogleCompleteProfilePage(draft: state.draft),
                    ),
                  );
                }
              } else if (state is AuthClaimRequired) {
                _openClaim(state.identifier);
              } else if (state is AuthFailure) {
                if (state.needsForgotPasswordRedirect) {
                  showDialog<void>(
                    context: context,
                    builder: (dialogContext) => AlertDialog(
                      title: const Text('تعيين كلمة مرور جديدة'),
                      content: Text(state.message),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(dialogContext),
                          child: const Text('إلغاء'),
                        ),
                        ElevatedButton(
                          onPressed: () {
                            Navigator.pop(dialogContext);
                            _openForgotPassword();
                          },
                          child: const Text('نسيت كلمة المرور'),
                        ),
                      ],
                    ),
                  );
                } else {
                  Utils.showSnackBar(
                    context: context,
                    msg: state.message,
                    color: ColorManager.error,
                  );
                }
              }
            },
            builder: (context, state) {
              return BusyOverlay(
                busy:
                    state is AuthLoading || _identify.state is IdentifyLoading,
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      const SizedBox(height: AppSize.s30),
                      _buildHeaderImage(),
                      const SizedBox(height: AppSize.s20),
                      Form(
                        key: _formState,
                        child: Column(
                          children: [
                            _buildIdentifierField(),
                            if (_showPassword) ...[
                              const SizedBox(height: AppSize.s20),
                              _buildPasswordField(),
                              _buildForgotPasswordRow(),
                            ],
                            const SizedBox(height: AppSize.s30),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppMargin.m40,
                              ),
                              child: MyButton(
                                title: _showPassword
                                    ? AppStrings.signInSubmitButton
                                    : 'متابعة',
                                onPressed: _showPassword
                                    ? _submitLogin
                                    : _continue,
                                minWidth: double.infinity,
                              ),
                            ),
                            const SizedBox(height: AppSize.s16),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppMargin.m40,
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Expanded(
                                    child: Divider(
                                      color: ColorManager.grey2.withValues(
                                        alpha: 0.5,
                                      ),
                                    ),
                                  ),
                                  const Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: AppMargin.m20,
                                    ),
                                    child: Text('أو'),
                                  ),
                                  Expanded(
                                    child: Divider(
                                      color: ColorManager.grey2.withValues(
                                        alpha: 0.5,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: AppMargin.m40,
                              ),
                              child: GoogleSignInButton(),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppMargin.m40,
                              ),
                              child: MyButton(
                                title: AppStrings.signInSignUpButton,
                                onPressed: _moveToSignUp,
                                minWidth: double.infinity,
                                variant: MyButtonVariant.secondary,
                              ),
                            ),
                            TextButton(
                              onPressed: () => _leaveSignIn(context),
                              child: const Text(
                                'متابعة بدون تسجيل',
                                style: TextStyle(fontSize: 15),
                              ),
                            ),
                            const SizedBox(height: 20),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Padding _buildHeaderImage() {
    return Padding(
      padding: const EdgeInsets.all(AppPadding.p10),
      child: Stack(
        children: [
          SizedBox(
            height: signInImageHight,
            child: const CircleAvatar(
              backgroundImage: AssetImage(ImageAssets.signInImage),
              radius: signInImageRadius,
            ),
          ),
          const Positioned(
            bottom: AppSize.s8,
            right: AppSize.s0,
            child: Icon(
              Icons.add,
              size: AppSize.s70,
              color: ColorManager.white,
            ),
          ),
        ],
      ),
    );
  }

  Container _buildIdentifierField() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: AppMargin.m40),
      child: Form(
        key: _idFormState,
        child: MyTextFormField(
          hint: AppStrings.signInEmailHint,
          controller: identifierController,
          blurrBorderColor: ColorManager.lightGrey,
          focusBorderColor: ColorManager.secondary,
          fillColor: ColorManager.white,
          validator: identifierValidator,
          keyBoardType: TextInputType.emailAddress,
          readOnly: _showPassword,
          icon: _showPassword
              ? IconButton(
                  key: const Key('edit_identifier'),
                  tooltip: 'تغيير',
                  icon: const Icon(Icons.edit, color: ColorManager.primary),
                  onPressed: _editIdentifier,
                )
              : const Icon(Icons.phone_android, color: ColorManager.primary),
        ),
      ),
    );
  }

  Container _buildPasswordField() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 40),
      child: MyTextFormField(
        hint: AppStrings.signInPasswordHint,
        controller: passwordController,
        isPassword: isPasswordVisible,
        blurrBorderColor: ColorManager.lightGrey,
        focusBorderColor: ColorManager.secondary,
        fillColor: ColorManager.white,
        validator: passwordValidator,
        icon: IconButton(
          icon: Icon(
            isPasswordVisible
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined,
          ),
          color: ColorManager.primary,
          onPressed: _togglePassword,
        ),
      ),
    );
  }

  Container _buildForgotPasswordRow() {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppPadding.p50,
        vertical: AppPadding.p10,
      ),
      alignment: Alignment.centerRight,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: _openForgotPassword,
            child: Text(
              AppStrings.signInForgetPasswordTextButton,
              style: Theme.of(
                context,
              ).textTheme.labelMedium!.copyWith(color: ColorManager.link),
            ),
          ),
          const SizedBox(height: 10),
          GestureDetector(
            key: const Key('open_email_change_request_signin'),
            onTap: () {
              final id = identifierController.text.trim();
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => EmailChangeRequestPage(
                    initialPhone: id.contains('@') ? null : id,
                  ),
                ),
              );
            },
            child: Text(
              'طلب تغيير البريد',
              style: Theme.of(
                context,
              ).textTheme.labelMedium!.copyWith(color: ColorManager.link),
            ),
          ),
        ],
      ),
    );
  }
}
