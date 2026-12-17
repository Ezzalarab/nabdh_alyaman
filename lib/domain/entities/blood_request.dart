class BloodRequest {
  const BloodRequest({
    required this.id,
    required this.bloodType,
    required this.locationId,
    required this.hospitalName,
    required this.lat,
    required this.lon,
    required this.urgency,
    required this.status,
    this.unitsNeeded = 1,
    this.patientName,
    this.expiresAt,
    this.createdAt,
    this.requesterId,
    this.notifiedCount,
  });

  final String id;
  final String bloodType;
  final int locationId;
  final String hospitalName;
  final double lat;
  final double lon;
  final int unitsNeeded;
  final String urgency;
  final String status;
  final String? patientName;
  final String? expiresAt;
  final String? createdAt;
  final String? requesterId;

  /// How many donors received the notification (only for the owner's list).
  final int? notifiedCount;

  bool get isOpen => status.toUpperCase() == 'OPEN';
}

class BloodRequestCreateParams {
  const BloodRequestCreateParams({
    required this.bloodType,
    required this.locationId,
    required this.hospitalName,
    required this.lat,
    required this.lon,
    this.patientName,
    required this.urgency,
    this.sharePhone = true,
  });

  final String bloodType;
  final int locationId;
  final String hospitalName;
  final double lat;
  final double lon;
  final String? patientName;
  final String urgency;

  /// Let the donors who receive the request see the phone and call.
  final bool sharePhone;
}

class BloodRequestPageResult {
  const BloodRequestPageResult({required this.items, this.nextCursor});

  final List<BloodRequest> items;
  final String? nextCursor;
}
