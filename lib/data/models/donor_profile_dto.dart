import '../../domain/entities/donor.dart';

/// REST `DonorProfile` + nested `User` from `GET /donors/me`.
class DonorProfileDto {
  DonorProfileDto({
    required this.userId,
    required this.fullName,
    required this.phone,
    this.secondaryPhone = '',
    required this.bloodType,
    this.email = '',
    this.emailMissing = false,
    this.emailVerified = false,
    this.birthDate = '',
    this.gender = '',
    this.areaText = '',
    this.isShown = true,
    this.isPhoneShown = true,
    this.isGpsOn = true,
    this.stateId,
    this.districtId,
    this.locationId,
    this.stateLabel = '',
    this.districtLabel = '',
    this.neighborhoodLabel = '',
    this.lat = '',
    this.lon = '',
    this.imageFileId = '',
    this.autoShowAt,
  });

  final String userId;
  final String fullName;
  final String phone;
  final String secondaryPhone;
  final String email;
  final bool emailMissing;
  final bool emailVerified;
  final String bloodType;
  final String birthDate;
  final String gender;
  final String areaText;
  final bool isShown;
  final bool isPhoneShown;
  final bool isGpsOn;
  final int? stateId;
  final int? districtId;
  final int? locationId;
  final String stateLabel;
  final String districtLabel;
  final String neighborhoodLabel;
  final String lat;
  final String lon;
  final String imageFileId;
  final DateTime? autoShowAt;

  factory DonorProfileDto.fromJson(Map<String, dynamic> json) {
    final user = json['user'];
    final userMap = user is Map ? Map<String, dynamic>.from(user) : null;

    String readString(String key) => json[key]?.toString() ?? '';

    final stateObj = json['state'];
    final districtObj = json['district'];
    final locationObj = json['location'];

    return DonorProfileDto(
      userId: _readId(json['userId'] ?? json['id'] ?? userMap?['id']),
      fullName: readString('fullName').isNotEmpty
          ? readString('fullName')
          : (userMap?['fullName']?.toString() ?? ''),
      phone: userMap?['phone']?.toString() ?? readString('phone'),
      secondaryPhone: readString('secondaryPhone'),
      email: userMap?['email']?.toString() ?? readString('email'),
      emailMissing: _readBool(userMap?['emailMissing'], defaultValue: false),
      emailVerified: _readBool(userMap?['emailVerified'], defaultValue: false),
      bloodType: readString('bloodType'),
      birthDate: _dateOnly(readString('birthDate')),
      gender: readString('gender'),
      areaText: readString('areaText'),
      isShown: _readBool(json['isShown'], defaultValue: true),
      isPhoneShown: _readBool(json['isPhoneShown'], defaultValue: true),
      isGpsOn: _readBool(json['isGpsOn'], defaultValue: true),
      stateId: _readInt(json['stateId']),
      districtId: _readInt(json['districtId']),
      locationId: _readInt(json['locationId']),
      stateLabel: _locationName(stateObj) ?? readString('stateName'),
      districtLabel: _locationName(districtObj) ?? readString('districtName'),
      neighborhoodLabel:
          _locationName(locationObj) ?? readString('locationName'),
      lat: json['lat']?.toString() ?? '',
      lon: json['lon']?.toString() ?? '',
      imageFileId: json['imageUrl']?.toString() ?? '',
      autoShowAt: DateTime.tryParse(
        json['autoShowAt']?.toString() ?? '',
      )?.toLocal(),
    );
  }

  Donor toDonor() {
    final stateValue = stateId?.toString() ?? stateLabel;
    final districtValue = districtId?.toString() ?? districtLabel;
    final neighborhoodValue = locationId?.toString() ?? neighborhoodLabel;

    return Donor(
      id: userId,
      email: email,
      emailMissing: emailMissing,
      emailVerified: emailVerified,
      name: fullName,
      phone: phone,
      secondaryPhone: secondaryPhone,
      bloodType: bloodType,
      state: stateValue,
      district: districtValue,
      neighborhood: neighborhoodValue,
      lat: lat,
      lon: lon,
      brithDate: birthDate,
      gender: gender,
      areaText: areaText,
      image: imageFileId,
      isShown: isShown ? '1' : '0',
      isShownPhone: isPhoneShown ? '1' : '0',
      isGpsOn: isGpsOn ? '1' : '0',
      autoShowAt: autoShowAt,
    );
  }

  static String _readId(dynamic value) {
    if (value == null) return '';
    return value.toString();
  }

  static int? _readInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is double) return value.toInt();
    return int.tryParse(value.toString());
  }

  static bool _readBool(dynamic value, {required bool defaultValue}) {
    if (value == null) return defaultValue;
    if (value is bool) return value;
    if (value is num) return value != 0;
    final s = value.toString().toLowerCase();
    if (s == 'true' || s == '1') return true;
    if (s == 'false' || s == '0') return false;
    return defaultValue;
  }

  static String? _locationName(dynamic obj) {
    if (obj is! Map) return null;
    final map = Map<String, dynamic>.from(obj);
    return map['nameAr']?.toString() ??
        map['name']?.toString() ??
        map['nameEn']?.toString();
  }
}

/// API sends ISO date-time (`1990-05-01T00:00:00.000Z`); the UI shows `YYYY-MM-DD`.
String _dateOnly(String raw) {
  final t = raw.indexOf('T');
  return t > 0 ? raw.substring(0, t) : raw;
}
