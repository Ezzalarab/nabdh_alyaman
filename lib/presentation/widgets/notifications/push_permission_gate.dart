import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/storage_keys.dart';
import '../../../core/notifications/fcm_service.dart';
import '../../../data/datasources/local/preferences_local_datasource.dart';
import '../../../di.dart' as di;
import '../../../domain/entities/auth_session.dart';
import '../../blocs/auth/auth_bloc.dart';
import '../../blocs/auth/auth_state.dart';
import '../../cubit/unread_count_cubit.dart';
import '../auth/email_verify_dialog.dart';

/// Once a user is signed in: loads the unread number and, the first time only,
/// explains notifications before the system asks for permission.
class PushPermissionGate extends StatefulWidget {
  const PushPermissionGate({super.key, required this.child});

  final Widget child;

  @override
  State<PushPermissionGate> createState() => _PushPermissionGateState();
}

class _PushPermissionGateState extends State<PushPermissionGate> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _onAuth(context.read<AuthBloc>().state);
    });
  }

  Future<void> _onAuth(AuthState state) async {
    if (state is! AuthAuthenticated) return;
    context.read<UnreadCountCubit>().refresh();
    await _explainPush();
    await _remindEmail(state.session);
  }

  /// Once a day, while the account's email is not confirmed. Only over this
  /// screen: a page opened on top keeps the user's attention.
  Future<void> _remindEmail(AuthenticatedSession session) async {
    final email = session.email ?? '';
    if (session.emailVerified || session.emailMissing || email.isEmpty) return;
    if (!di.gi.isRegistered<SharedPreferences>()) return;
    final prefs = di.gi<SharedPreferences>();
    final now = DateTime.now();
    final today = '${now.year}-${now.month}-${now.day}';
    final key = 'email_reminder.${session.userId}';
    if (prefs.getString(key) == today || !mounted) return;
    if (ModalRoute.of(context)?.isCurrent != true) return;
    await prefs.setString(key, today);
    if (!mounted) return;
    await showEmailVerifyDialog(context, email: email);
  }

  Future<void> _explainPush() async {
    if (!di.gi.isRegistered<FcmService>()) return;
    final prefs = di.gi<PreferencesLocalDataSource>();
    final fcm = di.gi<FcmService>();
    if (await prefs.isFlagSet(StorageKeys.pushExplained) ||
        await prefs.isFlagSet(StorageKeys.pushRequested)) {
      return;
    }
    if (!await fcm.needsPermission() || !mounted) return;
    await prefs.setFlag(StorageKeys.pushExplained);
    if (!mounted) return;
    final allow = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تنبيهات الاستغاثة'),
        content: const Text(
          'سنخبرك عندما يحتاج مريض قريب منك إلى فصيلتك. '
          'يمكنك تقليل التنبيهات أو كتمها أو إيقافها في أي وقت من إعدادات الإشعارات.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('ليس الآن'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('متابعة'),
          ),
        ],
      ),
    );
    if (allow == true) {
      await prefs.setFlag(StorageKeys.pushRequested);
      await fcm.requestPermission();
    }
  }

  @override
  Widget build(BuildContext context) => BlocListener<AuthBloc, AuthState>(
    listenWhen: (previous, current) =>
        current is AuthAuthenticated && previous is! AuthAuthenticated,
    listener: (_, state) => _onAuth(state),
    child: widget.child,
  );
}
