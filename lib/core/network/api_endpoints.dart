/// REST paths relative to [AppConfig.apiBaseUrl] (`/api/v1` included in base).
class ApiEndpoints {
  ApiEndpoints._();

  static const health = '/health';

  static const authLogin = '/auth/login';
  static const authRegister = '/auth/register';
  static const authRegisterCheck = '/auth/register/check';
  static const authRegisterStart = '/auth/register/start';
  static const authRegisterPending = '/auth/register/pending';
  static const authRegisterVerify = '/auth/register/verify';
  static const authRegisterComplete = '/auth/register/complete';
  static const authRefresh = '/auth/refresh';
  static const authGoogle = '/auth/google';
  static const authGoogleComplete = '/auth/google/complete';
  static const authLogout = '/auth/logout';
  static const authAccount = '/auth/account';
  static const authDevice = '/auth/device';
  static const authDeviceGuest = '/auth/device/guest';
  static const authForgotPassword = '/auth/forgot-password';
  static const authVerifyOtp = '/auth/verify-otp';
  static const authResetPassword = '/auth/reset-password';
  static const authProfileEmail = '/auth/profile/email';
  static const authEmailSendVerification = '/auth/email/send-verification';
  static const authEmailVerify = '/auth/email/verify';
  static const authPhoneChangeRequest = '/auth/phone/change/request';
  static const authPhoneChangeConfirm = '/auth/phone/change/confirm';
  static const authIdentify = '/auth/claim/identify';
  static const authClaimStart = '/auth/claim/start';
  static const authClaimVerify = '/auth/claim/verify';
  static const authClaimLookup = '/auth/claim/lookup';
  static const authClaimSendCode = '/auth/claim/send-code';
  static const authClaimEmailCode = '/auth/claim/email-code';
  static const authClaimComplete = '/auth/claim/complete';

  static String locationsDistricts(int stateId) =>
      '/locations/$stateId/districts';

  /// Public list under `/locations`.
  static const locationsStates = '/locations';
  static const String locationsTree = '/locations/tree';

  static const donorsMe = '/donors/me';
  static const donorsMeDonations = '/donors/me/donations';

  static String fileById(int fileId) => '/files/$fileId';

  /// POST `{ reason, details? }` — بلاغ عن متبرع (مستخدم مسجّل).
  static String donorReport(String id) => '/donors/$id/report';

  static const donorSearch = '/donor-search';
  static const donorSearchManual = '/donor-search/manual';
  static const donorSearchMap = '/donor-search/map';
  static String donorSearchPhone(String id) => '/donor-search/phone/$id';
  static const centers = '/centers';
  static const centersMe = '/centers/me';
  static const centersMeStock = '/centers/me/stock';
  static const centersMeStockHistory = '/centers/me/stock/history';
  static const centersMeDonations = '/centers/me/donations';

  static String centerById(int id) => '/centers/$id';

  static String centerStockById(int id) => '/centers/$id/stock';

  static const appConfig = '/app-config';

  static String appConfigKey(String key) => '/app-config/$key';

  static const notifications = '/notifications';

  static String notificationRead(int id) => '/notifications/$id/read';

  static const notificationsReadAll = '/notifications/read-all';

  static const notificationsUnreadCount = '/notifications/unread-count';

  static const notificationPreferences = '/notifications/preferences';

  static const bloodRequests = '/blood-requests';

  static const bloodRequestsMy = '/blood-requests/my';

  static String bloodRequestById(String id) => '/blood-requests/$id';

  static String bloodRequestContact(String id) => '/blood-requests/$id/contact';

  static String bloodRequestStatus(String id) => '/blood-requests/$id/status';

  /// POST `{ reason: SPAM|FAKE|ABUSIVE|OTHER, details? }` — بلاغ عن طلب (مستخدم مسجّل).
  static String bloodRequestReport(String id) => '/blood-requests/$id/report';
}
