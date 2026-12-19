import '../../domain/entities/donor.dart';

class DonorSearchResult {
  const DonorSearchResult({
    required this.userId,
    required this.fullName,
    required this.bloodType,
    this.phone,
    this.secondaryPhone,
    this.imageFileId,
    this.distanceKm,
    this.lat,
    this.lon,
    this.districtLabel,
    this.districtId,
    this.areaText = '',
    this.phoneHiddenReason,
  });

  final String userId;
  final String fullName;
  final String bloodType;
  final String? phone;
  final String? secondaryPhone;
  final String? imageFileId;
  final double? distanceKm;
  final double? lat;
  final double? lon;
  final String? districtLabel;
  final int? districtId;
  final String areaText;

  /// `DAILY_LIMIT` | `RESTRICTED` — فقط حين يُخفى الرقم بسبب حماية الخادم.
  final String? phoneHiddenReason;

  factory DonorSearchResult.fromJson(Map<String, dynamic> json) {
    double? readDouble(dynamic v) {
      if (v == null) return null;
      if (v is num) return v.toDouble();
      return double.tryParse(v.toString());
    }

    return DonorSearchResult(
      userId: (json['userId'] ?? json['id']).toString(),
      fullName: json['fullName']?.toString() ?? '',
      bloodType: json['bloodType']?.toString() ?? '',
      phone: json['phone']?.toString(),
      secondaryPhone: json['secondaryPhone']?.toString(),
      imageFileId: json['imageUrl']?.toString(),
      distanceKm: readDouble(json['distanceKm'] ?? json['distance_km']),
      lat: readDouble(json['lat']),
      lon: readDouble(json['lon']),
      districtLabel: json['districtName']?.toString(),
      districtId: int.tryParse(json['districtId']?.toString() ?? ''),
      areaText: json['areaText']?.toString().trim() ?? '',
      phoneHiddenReason: _readReason(json['phoneHiddenReason']),
    );
  }

  static String? _readReason(dynamic v) {
    final s = v?.toString().trim();
    return (s == null || s.isEmpty) ? null : s;
  }

  /// [districtName] labels the card when several districts were searched.
  Donor toDonor({String? districtName}) {
    final place = districtLabel ?? districtName ?? '';
    final withArea = areaText.isEmpty
        ? place
        : (place.isEmpty ? areaText : '$place، $areaText');
    final neighborhood = distanceKm != null
        ? '${distanceKm!.toStringAsFixed(1)} كم'
              '${areaText.isEmpty ? '' : ' · $areaText'}'
        : withArea;
    return Donor(
      id: userId,
      email: '',
      name: fullName,
      phone: phone ?? '',
      secondaryPhone: phone == null ? '' : secondaryPhone ?? '',
      bloodType: bloodType,
      state: '',
      district: '',
      neighborhood: neighborhood,
      lat: lat?.toString() ?? '',
      lon: lon?.toString() ?? '',
      brithDate: '',
      image: imageFileId ?? '',
      isShown: '1',
      isShownPhone: phone != null ? '1' : '0',
      isGpsOn: '1',
      token: '',
      phoneHiddenReason: phone == null ? phoneHiddenReason : null,
    );
  }
}

/// A page of `GET /donor-search/manual`.
class DonorSearchPageResult {
  const DonorSearchPageResult({
    required this.items,
    this.nextCursor,
    this.nearby = const [],
    this.typeTotals = const {},
  });

  final Map<String, int> typeTotals;
  final List<DonorSearchResult> items;
  final int? nextCursor;
  final List<DonorSearchResult> nearby;

  factory DonorSearchPageResult.fromJson(dynamic data) {
    List<DonorSearchResult> read(dynamic raw) => raw is List
        ? raw
              .map(
                (e) => DonorSearchResult.fromJson(
                  Map<String, dynamic>.from(e as Map),
                ),
              )
              .toList(growable: false)
        : const [];
    if (data is List) return DonorSearchPageResult(items: read(data));
    if (data is Map) {
      final next = data['nextCursor'];
      return DonorSearchPageResult(
        items: read(data['items'] ?? data['data']),
        nextCursor: next == null ? null : int.tryParse(next.toString()),
        nearby: read(data['nearby']),
        typeTotals: {
          if (data['byBloodType'] case final Map counts)
            for (final e in counts.entries)
              e.key.toString(): (e.value as num).toInt(),
        },
      );
    }
    return const DonorSearchPageResult(items: []);
  }
}
