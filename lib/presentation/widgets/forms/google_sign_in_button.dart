import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/auth/google_identity.dart';
import '../../blocs/app_config/app_config_bloc.dart';
import '../../blocs/auth/auth_bloc.dart';
import '../../blocs/auth/auth_event.dart';
import 'my_button.dart';

/// «المتابعة بجوجل»: shown on Android builds that carry the client ID, while
/// app-config `google_signin_enabled` is 'true'.
class GoogleSignInButton extends StatelessWidget {
  const GoogleSignInButton({super.key, this.supported});

  /// Overrides [googleSignInSupported] in tests.
  final bool? supported;

  @override
  Widget build(BuildContext context) {
    if (!(supported ?? googleSignInSupported)) return const SizedBox.shrink();
    return BlocBuilder<AppConfigBloc, AppConfigState>(
      builder: (context, _) {
        if (!context.read<AppConfigBloc>().data.googleSignInEnabled) {
          return const SizedBox.shrink();
        }
        return MyButton(
          key: const Key('google_sign_in'),
          title: 'المتابعة بجوجل',
          icon: Icons.account_circle_outlined,
          variant: MyButtonVariant.secondary,
          minWidth: double.infinity,
          onPressed: () {
            FocusManager.instance.primaryFocus?.unfocus();
            context.read<AuthBloc>().add(GoogleSignInRequested());
          },
        );
      },
    );
  }
}
