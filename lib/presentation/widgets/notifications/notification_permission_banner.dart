import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../core/notifications/fcm_service.dart';
import '../../../di.dart' as di;
import '../../resources/color_manageer.dart';

/// Red strip shown while the phone blocks this app's notifications; tapping it
/// opens the system settings. Re-checks when the user comes back from there.
class NotificationPermissionBanner extends StatefulWidget {
  const NotificationPermissionBanner({super.key});

  @override
  State<NotificationPermissionBanner> createState() =>
      _NotificationPermissionBannerState();
}

class _NotificationPermissionBannerState
    extends State<NotificationPermissionBanner>
    with WidgetsBindingObserver {
  bool _blocked = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _check();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _check();
  }

  Future<void> _check() async {
    if (!di.gi.isRegistered<FcmService>()) return;
    final blocked = await di.gi<FcmService>().needsPermission();
    if (mounted && blocked != _blocked) setState(() => _blocked = blocked);
  }

  @override
  Widget build(BuildContext context) {
    if (!_blocked) return const SizedBox.shrink();
    return Material(
      color: ColorManager.error.withValues(alpha: 0.08),
      child: ListTile(
        leading: const Icon(Icons.notifications_off, color: ColorManager.error),
        title: const Text('الإشعارات موقوفة من إعدادات الهاتف'),
        subtitle: const Text('اضغط لفتح الإعدادات والسماح بها'),
        onTap: openAppSettings,
      ),
    );
  }
}
