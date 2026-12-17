import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/navigation/app_keys.dart';
import '../../core/notifications/notification_router.dart';
import '../../core/notifications/visible_screen.dart';
import '../blocs/auth/auth_bloc.dart';
import '../blocs/auth/auth_state.dart';
import '../blocs/notifications/notifications_bloc.dart';
import '../cubit/unread_count_cubit.dart';
import '../widgets/notifications/push_banner.dart';

/// Subscribes to push messages once for the whole app. A message received
/// while the app is open shows an in-app banner; tapping a system notification
/// opens its destination.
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

class _PushMessageListenerState extends State<PushMessageListener>
    with WidgetsBindingObserver {
  final NotificationRouter _router = NotificationRouter();
  final PushBannerController _banner = PushBannerController();
  late final StreamSubscription<RemoteMessage> _foreground;
  late final StreamSubscription<RemoteMessage> _opened;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _foreground = widget.foregroundMessages.listen(_onForeground);
    _opened = widget.openedMessages.listen((m) => _open(m.data));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _foreground.cancel();
    _opened.cancel();
    _banner.dismiss();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _signedIn) {
      _refreshUnread();
      // Pushes that arrived in the background are not in an open list yet.
      final notifications = context.read<NotificationsBloc>();
      if (notifications.state is NotificationsLoaded) {
        notifications.add(NotificationsLoadRequested());
      }
    }
  }

  bool get _signedIn => context.read<AuthBloc>().state is AuthAuthenticated;

  void _refreshUnread() => context.read<UnreadCountCubit>().refresh();

  void _onForeground(RemoteMessage message) {
    if (_signedIn) {
      context.read<NotificationsBloc>().add(NotificationReceived(message));
      _refreshUnread();
    }

    final requestId = bloodRequestIdOf(message.data);
    final title =
        message.notification?.title ??
        (requestId != null ? 'طلب دم جديد' : null);
    if (title == null || VisibleScreen.hides(requestId)) return;
    final overlay = appNavigatorKey.currentState?.overlay;
    if (overlay == null) return;
    _banner.show(
      overlay,
      PushBannerData(
        title: title,
        body: message.notification?.body ?? '',
        data: message.data,
      ),
      onOpen: (banner) => _open(banner.data),
    );
  }

  void _open(Map<String, dynamic> data) {
    final navigatorContext = appNavigatorKey.currentContext;
    if (navigatorContext == null || data.isEmpty) return;
    final id = int.tryParse(data['notificationId']?.toString() ?? '');
    if (id != null && _signedIn) {
      final unread = context.read<UnreadCountCubit>();
      context.read<NotificationsBloc>().add(NotificationMarkReadRequested(id));
      Future<void>.delayed(const Duration(seconds: 2), unread.refresh);
    }
    _router.handleData(navigatorContext, data);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
