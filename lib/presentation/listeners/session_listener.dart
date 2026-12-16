import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/navigation/app_keys.dart';
import '../blocs/auth/auth_bloc.dart';
import '../blocs/auth/auth_state.dart';
import '../blocs/center/center_bloc.dart';
import '../blocs/notifications/notifications_bloc.dart';
import '../blocs/profile/profile_bloc.dart';
import '../blocs/search/search_bloc.dart';
import '../cubit/unread_count_cubit.dart';
import '../pages/home_page.dart';

/// The single place that reacts to signing out: clears the app-wide blocs and,
/// after a logout or a rejected session, returns to the home page.
/// (Account deletion navigates from its own page.)
class SessionListener extends StatelessWidget {
  const SessionListener({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthBloc, AuthState>(
      // A failed login or sign-up also ends in AuthUnauthenticated, right after
      // AuthFailure; nothing to clear then.
      listenWhen: (previous, current) =>
          current is AuthUnauthenticated && previous is! AuthFailure,
      listener: (context, state) {
        context.read<ProfileBloc>().add(ProfileResetRequested());
        context.read<CenterBloc>().add(CenterResetRequested());
        context.read<NotificationsBloc>().add(NotificationsResetRequested());
        context.read<UnreadCountCubit>().reset();
        context.read<SearchBloc>().add(const SearchResetRequested());

        final message = switch (state) {
          AuthLoggedOut() => 'تم تسجيل الخروج',
          AuthSessionEnded() => 'انتهت الجلسة، يُرجى تسجيل الدخول مرة أخرى',
          _ => null,
        };
        if (message == null) return;
        appNavigatorKey.currentState?.pushAndRemoveUntil(
          MaterialPageRoute<void>(builder: (_) => const HomePage()),
          (_) => false,
        );
        appScaffoldMessengerKey.currentState
          ?..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(message)));
      },
      child: child,
    );
  }
}
