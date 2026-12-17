/// Non-sensitive [SharedPreferences] keys.
abstract final class StorageKeys {
  static const onboardingDone = 'onboarding_done';
  static const pushExplained = 'push_permission_explained';
  /// The system permission dialog has been shown (from the sign-in gate or the
  /// notifications page); neither asks again.
  static const pushRequested = 'push_permission_requested';
  static const sosHintDismissed = 'sos_hint_dismissed';
}
