import 'package:nabdh_alyaman/data/datasources/local/session_local_datasource.dart';

/// In-memory session storage; [throwOnRead] mimics a broken keystore.
class FakeSession implements SessionLocalDataSource {
  FakeSession({this.accessToken, this.refreshToken, this.userId, this.role});

  String? accessToken;
  String? refreshToken;
  String? userId;
  String? role;
  bool throwOnRead = false;
  int clearCalls = 0;

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    this.accessToken = accessToken;
    this.refreshToken = refreshToken;
  }

  @override
  Future<void> saveUserMeta({
    required String userId,
    required String role,
    String? phone,
    String? email,
    bool emailMissing = false,
    bool emailVerified = false,
  }) async {
    this.userId = userId;
    this.role = role;
  }

  @override
  Future<String?> getAccessToken() async {
    if (throwOnRead) throw Exception('keystore');
    return accessToken;
  }

  @override
  Future<String?> getRefreshToken() async {
    if (throwOnRead) throw Exception('keystore');
    return refreshToken;
  }

  @override
  Future<String?> getUserId() async => userId;

  @override
  Future<String?> getRole() async => role;

  @override
  Future<String?> getPhone() async => null;

  @override
  Future<String?> getEmail() async => null;

  @override
  Future<bool> getEmailMissing() async => false;

  @override
  Future<bool> getEmailVerified() async => false;

  @override
  Future<void> clearSession() async {
    clearCalls++;
    accessToken = null;
    refreshToken = null;
    userId = null;
    role = null;
  }
}
