import '../../domain/entities/blood_center.dart';

int readStockQty(Map<String, dynamic> map, String key) {
  final v = map[key];
  if (v is int) return v;
  if (v is num) return v.toInt();
  return int.tryParse(v?.toString() ?? '') ?? 0;
}

String? locationName(dynamic obj) {
  if (obj is! Map) return null;
  final m = Map<String, dynamic>.from(obj);
  return m['nameAr']?.toString() ??
      m['name']?.toString() ??
      m['nameEn']?.toString();
}

int? readInt(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is double) return value.toInt();
  return int.tryParse(value.toString());
}

/// `bloodStock` comes as a list of `{bloodType, quantity}`; older payloads used
/// a map keyed by blood type. Both become `{'A+': n, ...}`.
Map<String, dynamic> _stockMap(dynamic stock) {
  if (stock is Map) return Map<String, dynamic>.from(stock);
  final out = <String, dynamic>{};
  if (stock is List) {
    for (final row in stock) {
      if (row is Map && row['bloodType'] != null) {
        out[row['bloodType'].toString().toUpperCase()] = row['quantity'];
      }
    }
  }
  return out;
}

BloodCenter bloodCenterFromApiJson(Map<String, dynamic> json) {
  final stockMap = _stockMap(json['bloodStock']);
  final user = json['user'];
  final userMap = user is Map ? Map<String, dynamic>.from(user) : null;

  final facility = json['facility'];
  final facilityMap = facility is Map
      ? Map<String, dynamic>.from(facility)
      : null;
  final isFacility = json['isFacility'] == true;
  final phones = <String>[
    if (facilityMap?['phones'] is List)
      for (final p in facilityMap!['phones'] as List)
        if (p.toString().trim().isNotEmpty) p.toString().trim(),
  ];

  return BloodCenter(
    isFacility: isFacility,
    phones: phones,
    hasBloodBank: facilityMap?['hasBloodBank']?.toString() ?? 'UNKNOWN',
    name: json['name']?.toString() ?? '',
    email: json['email']?.toString() ?? '',
    password: '',
    phone: userMap?['phone']?.toString() ?? json['phone']?.toString() ?? '',
    state: locationName(json['state']) ?? '',
    district: locationName(json['district']) ?? '',
    neighborhood:
        json['locationName']?.toString() ??
        locationName(json['location']) ??
        '',
    image: json['imageUrl']?.toString() ?? '',
    lastUpdate:
        json['lastUpdate']?.toString() ?? json['updatedAt']?.toString() ?? '',
    lat: json['lat']?.toString() ?? '',
    lon: json['lon']?.toString() ?? '',
    token: '',
    status: '1',
    stateId: readInt(json['stateId']),
    districtId: readInt(json['districtId']),
    locationId: readInt(json['locationId']),
    aPlus: readStockQty(stockMap, 'A+'),
    aMinus: readStockQty(stockMap, 'A-'),
    bPlus: readStockQty(stockMap, 'B+'),
    bMinus: readStockQty(stockMap, 'B-'),
    abPlus: readStockQty(stockMap, 'AB+'),
    abMinus: readStockQty(stockMap, 'AB-'),
    oPlus: readStockQty(stockMap, 'O+'),
    oMinus: readStockQty(stockMap, 'O-'),
  );
}
