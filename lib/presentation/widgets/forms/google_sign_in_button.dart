import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/auth/google_identity.dart';
import '../../blocs/app_config/app_config_bloc.dart';
import '../../blocs/auth/auth_bloc.dart';
import '../../blocs/auth/auth_event.dart';
import '../../resources/color_manageer.dart';
import '../../resources/values_manager.dart';

/// «المتابعة بجوجل» followed by an «أو» divider, for the top of a form: shown on
/// Android builds that carry the client ID, while app-config
/// `google_signin_enabled` is 'true'.
class GoogleSignInButton extends StatelessWidget {
  const GoogleSignInButton({super.key, this.supported});

  /// Overrides [googleSignInSupported] in tests.
  final bool? supported;

  /// Whether the button takes any space, for forms that lay out around it.
  static bool isShown(BuildContext context) =>
      googleSignInSupported &&
      context.read<AppConfigBloc>().data.googleSignInEnabled;

  @override
  Widget build(BuildContext context) {
    if (!(supported ?? googleSignInSupported)) return const SizedBox.shrink();
    return BlocBuilder<AppConfigBloc, AppConfigState>(
      builder: (context, _) {
        if (!context.read<AppConfigBloc>().data.googleSignInEnabled) {
          return const SizedBox.shrink();
        }
        return const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _Button(),
            SizedBox(height: AppSize.s16),
            _OrDivider(),
            SizedBox(height: AppSize.s16),
          ],
        );
      },
    );
  }
}

/// Google's light "Sign in with Google" style, kept light in every theme.
class _Button extends StatelessWidget {
  const _Button();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        key: const Key('google_sign_in'),
        style: OutlinedButton.styleFrom(
          backgroundColor: ColorManager.white,
          foregroundColor: const Color(0xFF1F1F1F),
          side: const BorderSide(color: Color(0xFF747775)),
        ),
        onPressed: () {
          FocusManager.instance.primaryFocus?.unfocus();
          context.read<AuthBloc>().add(GoogleSignInRequested());
        },
        icon: SvgPicture.asset(
          'assets/images/google_g.svg',
          width: AppSize.s20,
          height: AppSize.s20,
        ),
        label: const Text('المتابعة بجوجل', textAlign: TextAlign.center),
      ),
    );
  }
}

class _OrDivider extends StatelessWidget {
  const _OrDivider();

  @override
  Widget build(BuildContext context) {
    final line = Expanded(
      child: Divider(color: ColorManager.grey2.withValues(alpha: 0.5)),
    );
    return Row(
      children: [
        line,
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: AppMargin.m20),
          child: Text('أو'),
        ),
        line,
      ],
    );
  }
}
