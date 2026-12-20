abstract class Failure {}

class OffLineFailure extends Failure {}

class ServerFailure extends Failure {}

class EmptyCacheFailure extends Failure {}

class WrongDataFailure extends Failure {}

class UnknownFailure extends Failure {}

class InvalidEmailFailure extends Failure {}

class WeekPasswordFailure extends Failure {}

class EmailAlreadyRegisteredFailure extends Failure {}

class DoesnotSaveData extends Failure {}

/// Transport / timeout / DNS (REST client).
class NetworkFailure extends Failure {}

/// 401 — e.g. expired or invalid JWT after refresh attempt.
class UnauthorizedFailure extends Failure {
  UnauthorizedFailure({this.message, this.apiCode});
  final String? message;

  /// e.g. `USE_GOOGLE_SIGNIN` from a password login.
  final String? apiCode;
}

/// 403 — may include [apiCode] such as `BLOCKED` or `NEEDS_FIREBASE_PASSWORD`.
class ForbiddenFailure extends Failure {
  ForbiddenFailure({this.message, this.apiCode, this.claim});
  final String? message;
  final String? apiCode;

  /// With `ACCOUNT_CLAIMABLE`: `register` (record has no email) or
  /// `forgot_password` (record has an email).
  final String? claim;

  bool get isAccountClaimable => apiCode == 'ACCOUNT_CLAIMABLE';
}

/// Server rejected specific fields (`fields` in the body): field → Arabic text.
class FieldErrorsFailure extends Failure {
  FieldErrorsFailure({required this.fields, this.message});
  final Map<String, String> fields;
  final String? message;
}

/// 400 validation / bad request.
class ValidationFailure extends Failure {
  ValidationFailure({this.message, this.apiCode});
  final String? message;

  /// e.g. `REGISTER_TOKEN_EXPIRED`.
  final String? apiCode;
}

/// 429 throttling.
class ThrottledFailure extends Failure {
  ThrottledFailure({this.message, this.retryAfterSeconds});
  final String? message;
  final int? retryAfterSeconds;
}

/// 404 — resource missing (e.g. a deleted donor or request).
class NotFoundFailure extends Failure {
  NotFoundFailure({this.message});
  final String? message;
}

/// 409 — duplicate or conflicting data.
class ConflictFailure extends Failure {
  ConflictFailure({this.message, this.apiCode, this.claim});
  final String? message;

  /// e.g. `ACCOUNT_CLAIMABLE`, `ACCOUNT_CONFLICT`, `ACCOUNT_ALREADY_CLAIMED`.
  final String? apiCode;
  final String? claim;

  bool get isAccountClaimable => apiCode == 'ACCOUNT_CLAIMABLE';
}

/// Any other 4xx the app has no dedicated type for.
class ApiFailure extends Failure {
  ApiFailure({required this.statusCode, this.message});
  final int statusCode;
  final String? message;
}

/// Server [message] only when it is written in Arabic; the API still
/// returns English for some errors, which must not reach the user as is.
String? arabicServerMessage(String? message) {
  if (message == null || message.isEmpty) return null;
  // English texts the API still sends for the verification codes.
  final lower = message.toLowerCase();
  if (lower.contains('otp') && lower.contains('invalid')) {
    return 'الرمز غير صحيح أو انتهت صلاحيته';
  }
  return RegExp(r'[\u0600-\u06FF]').hasMatch(message) ? message : null;
}

String getFailureMessage(Failure failur) {
  if (failur is FieldErrorsFailure) {
    return failur.fields.values.first;
  }
  if (failur is UnauthorizedFailure) {
    return arabicServerMessage(failur.message) ??
        'انتهت الجلسة، يُرجى تسجيل الدخول مرة أخرى';
  }
  if (failur is ForbiddenFailure) {
    return arabicServerMessage(failur.message) ?? 'تم رفض الطلب';
  }
  if (failur is ValidationFailure) {
    return arabicServerMessage(failur.message) ??
        'تأكد من صحة البيانات المدخلة';
  }
  if (failur is ThrottledFailure) {
    return arabicServerMessage(failur.message) ??
        'تم تجاوز الحد المسموح، حاول لاحقًا';
  }
  if (failur is NotFoundFailure) {
    return arabicServerMessage(failur.message) ??
        'البيانات المطلوبة غير موجودة أو تم حذفها';
  }
  if (failur is ConflictFailure) {
    return arabicServerMessage(failur.message) ??
        'البيانات موجودة مسبقًا أو تتعارض مع بيانات أخرى';
  }
  if (failur is ApiFailure) {
    return arabicServerMessage(failur.message) ??
        'تعذّر تنفيذ الطلب (رمز ${failur.statusCode})';
  }
  if (failur is NetworkFailure) {
    return 'تعذّر الاتصال بالخادم؛ تحقق من الإنترنت';
  }

  switch (failur.runtimeType) {
    case const (OffLineFailure):
      return "لا يوجد إنترنت";
    case const (WrongDataFailure):
      return "تأكد من صحة البيانات المدخلة";
    case const (ServerFailure):
      return "خطأ في الخادم، حاول مرة أخرى لاحقًا";
    case const (EmptyCacheFailure):
      return "لا توجد بيانات محلية";
    case const (UnknownFailure):
      return "خطأ غير معروف";
    case const (InvalidEmailFailure):
      return "تحقق من صحة بريدك الإلكتروني";
    case const (DoesnotSaveData):
      return "لم يتم تحديث البيانات";
    default:
      return "خطأ غير معروف";
  }
}
