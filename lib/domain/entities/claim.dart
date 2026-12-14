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

/// جسم `POST auth/claim/complete`.
class ClaimCompleteParams extends Equatable {
  const ClaimCompleteParams({
    required this.identifier,
    required this.password,
    required this.fullName,
    required this.bloodType,
    required this.gender,
    this.code,
    this.email,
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
  final String gender;
  final String? code;
  final String? email;
  final int? stateId;
  final int? districtId;
  final int? locationId;
  final String? localityText;
  final DateTime? birthDate;
  final double? lat;
  final double? lon;

  Map<String, dynamic> toJson() {
    final code = this.code?.trim();
    final email = this.email?.trim();
    final locality = localityText?.trim();
    return {
      'identifier': identifier,
      if (code != null && code.isNotEmpty) 'code': code,
      'password': password,
      if (email != null && email.isNotEmpty) 'email': email,
      'fullName': fullName.trim(),
      'bloodType': bloodType,
      'gender': gender,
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
        email,
        stateId,
        districtId,
        locationId,
        localityText,
        birthDate,
        lat,
        lon,
      ];
}
