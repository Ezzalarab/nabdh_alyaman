import 'package:nabdh_alyaman/data/datasources/local/preferences_local_datasource.dart';

class FakePreferences implements PreferencesLocalDataSource {
  final Map<String, String> strings = {};

  @override
  Future<String?> getString(String key) async => strings[key];

  @override
  Future<void> setString(String key, String value) async =>
      strings[key] = value;

  final Map<String, bool> _emailDismissed = {};
  final Set<String> flags = {};

  @override
  Future<bool> isFlagSet(String key) async => flags.contains(key);

  @override
  Future<void> setFlag(String key) async => flags.add(key);

  @override
  Future<String> getOrCreateDeviceId() async => 'test-device-id';

  @override
  Future<bool> isEmailCompletionPromptDismissed(String userId) async =>
      _emailDismissed[userId] ?? false;

  @override
  Future<void> setEmailCompletionPromptDismissed(
    String userId,
    bool value,
  ) async {
    _emailDismissed[userId] = value;
  }
}
