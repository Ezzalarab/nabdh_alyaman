import 'package:equatable/equatable.dart';

/// بيانات المتبرع المحفوظة لدينا، تُعرض للمراجعة قبل المطالبة بالحساب.
class ClaimPrefill extends Equatable {
  const ClaimPrefill({
    required this.fullName,
    required this.bloodType,
    required this.gender,
    this.birthDate,
    this.locationId,
    this.stateId,
    this.districtId,
    this.localityText,
    this.lastDonationAt,
  });

  final String fullName;
  final String bloodType;
  final String gender;
  final DateTime? birthDate;
  final int? locationId;
  final int? stateId;
  final int? districtId;
  final String? localityText;
  final DateTime? lastDonationAt;

  @override
  List<Object?> get props => [
    fullName,
    bloodType,
    gender,
    birthDate,
    locationId,
    stateId,
    districtId,
    localityText,
    lastDonationAt,
  ];
}

enum ClaimVerification { none, email, phone }

/// ردّ `POST auth/claim/lookup`.
class ClaimLookup extends Equatable {
  const ClaimLookup({
    required this.claimable,
    this.verification = ClaimVerification.none,
    this.masked,
    this.prefill,
  });

  const ClaimLookup.notClaimable() : this(claimable: false);

  final bool claimable;
  final ClaimVerification verification;

  /// البريد أو الهاتف المقنّع الذي أُرسل إليه الرمز.
  final String? masked;
  final ClaimPrefill? prefill;

  bool get needsCode => verification != ClaimVerification.none;

  @override
  List<Object?> get props => [claimable, verification, masked, prefill];
}

/// الخطوة التالية بعد كتابة الهاتف/البريد (`POST auth/claim/identify`).
enum IdentifyNext { login, claim, register }

class IdentifyResult extends Equatable {
  const IdentifyResult({
    required this.next,
    this.verification = ClaimVerification.none,
  });

  final IdentifyNext next;

  /// عند [IdentifyNext.claim] فقط: قناة الرمز المتاحة (بلا قناع).
  final ClaimVerification verification;

  @override
  List<Object?> get props => [next, verification];
}

/// ردّ `POST auth/claim/verify`: توكن المطالبة وبيانات السجل بعد التحقق.
class ClaimVerified extends Equatable {
  const ClaimVerified({required this.claimToken, required this.prefill});

  final String claimToken;
  final ClaimPrefill prefill;

  @override
  List<Object?> get props => [claimToken, prefill];
}

/// جسم `POST auth/claim/complete`.
class ClaimCompleteParams extends Equatable {
  const ClaimCompleteParams({
    required this.identifier,
    required this.password,
    required this.fullName,
    required this.bloodType,
    this.gender,
    this.code,
    this.claimToken,
    this.email,
    this.emailCode,
    this.stateId,
    this.districtId,
    this.locationId,
    this.localityText,
    this.birthDate,
    this.lat,
    this.lon,
  });

  final String identifier;
  final String password;
  final String fullName;
  final String bloodType;
  final String? gender;
  final String? code;

  /// من `claim/verify`؛ يغني عن [code].
  final String? claimToken;
  final String? email;

  /// Code sent to the new [email] (record had none).
  final String? emailCode;
  final int? stateId;
  final int? districtId;
  final int? locationId;
  final String? localityText;
  final DateTime? birthDate;
  final double? lat;
  final double? lon;

  Map<String, dynamic> toJson() {
    final code = this.code?.trim();
    final token = claimToken?.trim();
    final email = this.email?.trim();
    final locality = localityText?.trim();
    return {
      'identifier': identifier,
      if (token != null && token.isNotEmpty)
        'claimToken': token
      else if (code != null && code.isNotEmpty)
        'code': code,
      'password': password,
      if (email != null && email.isNotEmpty) 'email': email,
      if (email != null && email.isNotEmpty && (emailCode ?? '').isNotEmpty)
        'emailCode': emailCode,
      'fullName': fullName.trim(),
      'bloodType': bloodType,
      if (gender != null && gender!.isNotEmpty) 'gender': gender,
      'stateId': ?stateId,
      'districtId': ?districtId,
      'locationId': ?locationId,
      if (locality != null && locality.isNotEmpty) 'localityText': locality,
      if (birthDate != null) 'birthDate': birthDate!.toUtc().toIso8601String(),
      'lat': ?lat,
      'lon': ?lon,
    };
  }

  @override
  List<Object?> get props => [
    identifier,
    password,
    fullName,
    bloodType,
    gender,
    code,
    claimToken,
    email,
    emailCode,
    stateId,
    districtId,
    locationId,
    localityText,
    birthDate,
    lat,
    lon,
  ];
}
