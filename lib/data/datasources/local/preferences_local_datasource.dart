/// Small non-sensitive preferences (device id, onboarding flags, etc.).
abstract class PreferencesLocalDataSource {
  /// Stable per-install UUID for [x-device-id] header.
  Future<String> getOrCreateDeviceId();

  /// One-time hints; [key] is one of the [StorageKeys].
  Future<bool> isFlagSet(String key);

  Future<void> setFlag(String key);

  /// Small string values (last sent push registration, chosen area).
  Future<String?> getString(String key);

  Future<void> setString(String key, String value);

  Future<bool> isEmailCompletionPromptDismissed(String userId);

  Future<void> setEmailCompletionPromptDismissed(String userId, bool value);
}
