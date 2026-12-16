/// Small non-sensitive preferences (device id, onboarding flags, etc.).
abstract class PreferencesLocalDataSource {
  /// Stable per-install UUID for [x-device-id] header.
  Future<String> getOrCreateDeviceId();

  Future<bool> isOnboardingDone();

  Future<void> setOnboardingDone(bool value);

  /// One-time hints; [key] is one of the [StorageKeys].
  Future<bool> isFlagSet(String key);

  Future<void> setFlag(String key);

  Future<bool> isEmailCompletionPromptDismissed(String userId);

  Future<void> setEmailCompletionPromptDismissed(String userId, bool value);
}
