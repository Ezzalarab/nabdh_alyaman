import '../../domain/entities/claim.dart';

DateTime? _date(dynamic v) {
  if (v == null) return null;
  return DateTime.tryParse(v.toString());
}

int? _int(dynamic v) {
  if (v == null) return null;
  if (v is num) return v.toInt();
  return int.tryParse(v.toString());
}

String? _str(dynamic v) {
  final s = v?.toString().trim();
  return (s == null || s.isEmpty) ? null : s;
}

ClaimPrefill? claimPrefillFromJson(dynamic raw) {
  if (raw is! Map) return null;
  final json = Map<String, dynamic>.from(raw);
  return ClaimPrefill(
    fullName: json['fullName']?.toString() ?? '',
    bloodType: json['bloodType']?.toString() ?? '',
    gender: json['gender']?.toString() ?? '',
    birthDate: _date(json['birthDate']),
    locationId: _int(json['locationId']),
    stateId: _int(json['stateId']),
    districtId: _int(json['districtId']),
    localityText: _str(json['localityText']),
    lastDonationAt: _date(json['lastDonationAt']),
  );
}

/// ردّ `claim/lookup`. أي شكل غير متوقع يُعامَل «غير قابل للمطالبة»
/// بدل أن يُسقط الشاشة.
ClaimLookup claimLookupFromJson(dynamic data) {
  if (data is! Map || data['claimable'] != true) {
    return const ClaimLookup.notClaimable();
  }
  final prefill = claimPrefillFromJson(data['prefill']);
  if (prefill == null) return const ClaimLookup.notClaimable();
  final verification = switch (data['verification']) {
    'email' => ClaimVerification.email,
    'phone' => ClaimVerification.phone,
    _ => ClaimVerification.none,
  };
  return ClaimLookup(
    claimable: true,
    verification: verification,
    masked: _str(data['masked']) ?? _str(data['maskedEmail']),
    prefill: prefill,
  );
}
