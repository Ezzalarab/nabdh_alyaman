/// Environment configuration for the REST API (Phase 0).
///
/// Run with e.g.:
/// `flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000/api/v1`
class AppConfig {
  const AppConfig();

  /// Base URL including `/api/v1` path (no trailing slash).
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    // Release builds use the server; local dev passes
    // --dart-define=API_BASE_URL=http://127.0.0.1:3000/api/v1
    defaultValue: 'https://nabdh.telqaia.com/api/v1',
  );

  /// Google **Web** client ID (the server checks the token against it):
  /// `--dart-define=GOOGLE_SERVER_CLIENT_ID=….apps.googleusercontent.com`.
  /// Empty hides the Google button.
  static const String googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
  );
}
