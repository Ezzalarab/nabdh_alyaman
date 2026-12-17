import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../domain/repositories/auth_repo.dart';

/// Asks for notification permission and re-registers the FCM token when it
/// rotates. The first registration happens in [AuthBloc] once a session exists.
class FcmService {
  FcmService({required AuthRepo authRepo}) : _authRepo = authRepo;

  final AuthRepo _authRepo;
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  Future<void> initialize() async {
    _messaging.onTokenRefresh.listen((_) async {
      if (await _authRepo.hasPersistedSession()) {
        await _authRepo.registerDeviceIfPossible();
      } else {
        await _authRepo.registerGuestDeviceIfPossible();
      }
    });
    // First run, or a new app version: the guest's token is on record.
    unawaited(_authRepo.registerGuestDeviceIfPossible());
  }

  /// Whether the system dialog may still be shown to this user.
  Future<bool> needsPermission() async {
    try {
      return !await Permission.notification.status.isGranted;
    } catch (_) {
      return false;
    }
  }

  /// Shows the system permission dialog, then registers the device (iOS has no
  /// token before the permission).
  Future<void> requestPermission() async {
    await _requestPermissionIfNeeded();
    if (await _authRepo.hasPersistedSession()) {
      await _authRepo.registerDeviceIfPossible();
    }
  }

  /// Subscribed once, by the app-level notification listener.
  Stream<RemoteMessage> get foregroundMessages => FirebaseMessaging.onMessage;

  Stream<RemoteMessage> get openedMessages =>
      FirebaseMessaging.onMessageOpenedApp;

  Future<RemoteMessage?> initialMessage() => _messaging.getInitialMessage();

  Future<void> _requestPermissionIfNeeded() async {
    try {
      await _messaging.requestPermission();
      final status = await Permission.notification.status;
      if (!status.isGranted) {
        await Permission.notification.request();
      }
    } catch (e) {
      if (kDebugMode) {
        print('FCM permission: $e');
      }
    }
  }
}
