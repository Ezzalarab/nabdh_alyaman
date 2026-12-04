import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/navigation/app_keys.dart';
import '../../core/notifications/notification_router.dart';
import '../blocs/auth/auth_bloc.dart';
import '../blocs/auth/auth_state.dart';
import '../blocs/notifications/notifications_bloc.dart';

/// Subscribes to push messages once for the whole app. A message received
/// while the app is open shows a SnackBar instead of taking over the screen;
/// tapping a system notification opens its destination.
class PushMessageListener extends StatefulWidget {
  const PushMessageListener({
    super.key,
    required this.foregroundMessages,
    required this.openedMessages,
    required this.child,
  });

  final Stream<RemoteMessage> foregroundMessages;
  final Stream<RemoteMessage> openedMessages;
  final Widget child;

  @override
  State<PushMessageListener> createState() => _PushMessageListenerState();
}

class _PushMessageListenerState extends State<PushMessageListener> {
  final NotificationRouter _router = NotificationRouter();
  late final StreamSubscription<RemoteMessage> _foreground;
  late final StreamSubscription<RemoteMessage> _opened;

  @override
  void initState() {
    super.initState();
    _foreground = widget.foregroundMessages.listen(_onForeground);
    _opened = widget.openedMessages.listen((m) => _open(m.data));
  }

  @override
  void dispose() {
    _foreground.cancel();
    _opened.cancel();
    super.dispose();
  }

  void _onForeground(RemoteMessage message) {
    if (context.read<AuthBloc>().state is AuthAuthenticated) {
      context.read<NotificationsBloc>().add(NotificationReceived(message));
    }

    final hasDestination = bloodRequestIdOf(message.data) != null;
    final title =
        message.notification?.title ?? (hasDestination ? 'طلب دم جديد' : null);
    if (title == null) return;
    final body = message.notification?.body;

    appScaffoldMessengerKey.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            body == null || body.isEmpty ? title : '$title\n$body',
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
          duration: const Duration(seconds: 6),
          persist: false,
          action: hasDestination
              ? SnackBarAction(
                  label: 'عرض',
                  onPressed: () => _open(message.data),
                )
              : null,
        ),
      );
  }

  void _open(Map<String, dynamic> data) {
    final navigatorContext = appNavigatorKey.currentContext;
    if (navigatorContext == null || data.isEmpty) return;
    _router.handleData(navigatorContext, data);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
