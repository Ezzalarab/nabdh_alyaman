import 'package:dio/dio.dart';
import 'package:geolocator/geolocator.dart';

import '../../../core/error/failures.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/api_exception_mapper.dart';
import '../../../domain/entities/donor_point.dart';
import '../../models/center_json_mapper.dart';
import '../../models/donor_search_result.dart';
import '../../../domain/entities/blood_center.dart';

abstract class SearchRemoteDataSource {
  Future<List<DonorSearchResult>> searchDonorsGeo({
    required String bloodType,
    required double lat,
    required double lon,
    int? stateId,
    bool includeCompatible = true,
  });

  Future<DonorSearchPageResult> searchDonorsManual({
    required String bloodType,
    int? stateId,
    List<int> districtIds = const [],
    bool includeCompatible = true,
    int? cursor,
    double? lat,
    double? lon,
  });

  Future<List<BloodCenter>> fetchCenters({
    int? stateId,
    int? districtId,
    double? lat,
    double? lon,
  });

  /// `POST /donors/:id/report`. يعيد `true` إن كان المستخدم قد أبلغ سابقًا.
  Future<MapDonors> mapDonors({
    required String bloodType,
    required int stateId,
    List<int> districtIds = const [],
  });

  /// Primary number first; empty when the numbers are not given.
  Future<List<String>> donorPhones(String donorId);

  Future<bool> reportDonor({
    required String donorId,
    required String reason,
    String? details,
  });
}

/// Radius for nearby-center search (km).
const double centersRadiusKm = 50;

class SearchRemoteDataSourceImpl implements SearchRemoteDataSource {
  SearchRemoteDataSourceImpl(this._api);

  final ApiClient _api;

  List<Map<String, dynamic>> _extractList(dynamic data) {
    if (data is List) {
      return data
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList(growable: false);
    }
    if (data is Map<String, dynamic>) {
      final raw = data['items'] ?? data['data'] ?? data['centers'];
      if (raw is List) {
        return raw
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList(growable: false);
      }
    }
    return [];
  }

  @override
  Future<List<DonorSearchResult>> searchDonorsGeo({
    required String bloodType,
    required double lat,
    required double lon,
    int? stateId,
    bool includeCompatible = true,
  }) async {
    try {
      final res = await _api.get<dynamic>(
        ApiEndpoints.donorSearch,
        queryParameters: {
          'bloodType': bloodType,
          'lat': lat,
          'lon': lon,
          'stateId': ?stateId,
          'includeCompatible': includeCompatible,
        },
      );
      final list = _extractList(res.data);
      return list.map(DonorSearchResult.fromJson).toList(growable: false);
    } on DioException catch (e) {
      throw mapDioExceptionToFailure(e);
    }
  }

  @override
  Future<DonorSearchPageResult> searchDonorsManual({
    required String bloodType,
    int? stateId,
    List<int> districtIds = const [],
    bool includeCompatible = true,
    int? cursor,
    double? lat,
    double? lon,
  }) async {
    try {
      final res = await _api.get<dynamic>(
        ApiEndpoints.donorSearchManual,
        queryParameters: {
          'bloodType': bloodType,
          'stateId': ?stateId,
          if (districtIds.isNotEmpty) 'districtIds': districtIds.join(','),
          'includeCompatible': includeCompatible,
          'limit': 50,
          'cursor': ?cursor,
          // With the searcher's position the server adds donors from nearby
          // areas when the chosen one has too few.
          if (lat != null && lon != null) ...{
            'expand': true,
            'lat': lat,
            'lon': lon,
          },
        },
      );
      return DonorSearchPageResult.fromJson(res.data);
    } on DioException catch (e) {
      throw mapDioExceptionToFailure(e);
    }
  }

  @override
  Future<MapDonors> mapDonors({
    required String bloodType,
    required int stateId,
    List<int> districtIds = const [],
  }) async {
    try {
      final res = await _api.get<dynamic>(
        ApiEndpoints.donorSearchMap,
        queryParameters: {
          'bloodType': bloodType,
          'stateId': stateId,
          if (districtIds.isNotEmpty) 'districtIds': districtIds.join(','),
          'includeCompatible': true,
          'phones': false,
        },
      );
      final data = Map<String, dynamic>.from(res.data as Map);
      final points = <DonorPoint>[];
      for (final raw in _extractList(data)) {
        final lat = raw['lat'], lon = raw['lon'];
        if (lat is! num || lon is! num) continue;
        points.add(
          DonorPoint(
            id: raw['userId'].toString(),
            lat: lat.toDouble(),
            lon: lon.toDouble(),
            name: raw['fullName']?.toString() ?? '',
            bloodType: raw['bloodType']?.toString() ?? '',
            hasPhone: raw['hasPhone'] == true,
          ),
        );
      }
      final total = (data['counts'] as Map?)?['total'];
      return MapDonors(
        points: points,
        total: total is num ? total.toInt() : points.length,
      );
    } on DioException catch (e) {
      throw mapDioExceptionToFailure(e);
    }
  }

  @override
  Future<List<String>> donorPhones(String donorId) async {
    try {
      final res = await _api.get<dynamic>(
        ApiEndpoints.donorSearchPhone(donorId),
      );
      final data = res.data;
      if (data is! Map) return const [];
      return [
        for (final key in ['phone', 'secondaryPhone'])
          if (data[key]?.toString() case final String n when n.isNotEmpty) n,
      ];
    } on DioException catch (e) {
      throw mapDioExceptionToFailure(e);
    }
  }

  @override
  Future<bool> reportDonor({
    required String donorId,
    required String reason,
    String? details,
  }) async {
    try {
      final trimmed = details?.trim();
      final res = await _api.post<dynamic>(
        ApiEndpoints.donorReport(donorId),
        data: {
          'reason': reason,
          if (trimmed != null && trimmed.isNotEmpty) 'details': trimmed,
        },
      );
      if (res.statusCode != 200 && res.statusCode != 201) {
        throw WrongDataFailure();
      }
      final data = res.data;
      return data is Map && data['alreadyReported'] == true;
    } on DioException catch (e) {
      throw mapDioExceptionToFailure(e);
    }
  }

  @override
  Future<List<BloodCenter>> fetchCenters({
    int? stateId,
    int? districtId,
    double? lat,
    double? lon,
  }) async {
    try {
      final res = await _api.get<dynamic>(
        ApiEndpoints.centers,
        queryParameters: {
          'stateId': ?stateId,
          'districtId': ?districtId,
          'lat': ?lat,
          'lon': ?lon,
          // Backend applies the geo filter only when radiusKm is sent.
          if (lat != null && lon != null) 'radiusKm': centersRadiusKm,
        },
      );
      final list = _extractList(res.data);
      return list.map(bloodCenterFromApiJson).toList(growable: false);
    } on DioException catch (e) {
      throw mapDioExceptionToFailure(e);
    }
  }
}

Position? _cachedPosition;
DateTime? _cachedPositionAt;

/// Best-effort current position for geo search. Never throws and never blocks
/// the search for long: a slow GPS fix falls back to the last known position
/// (or none), and a fresh fix is reused for a minute so the donors and centers
/// requests of one search don't each wait for it.
Future<Position?> tryCurrentPosition() {
  // The donors and the centers request ask at the same time: share one
  // lookup so a denied permission is asked once, not once per request.
  final running = _positionLookup;
  if (running != null) return running;
  final lookup = _lookupPosition().whenComplete(() => _positionLookup = null);
  _positionLookup = lookup;
  return lookup;
}

Future<Position?>? _positionLookup;
bool _askedForLocation = false;

/// The user asked for nearby results: the next search may ask for the
/// location permission again.
void allowLocationPrompt() => _askedForLocation = false;

Future<Position?> _lookupPosition() async {
  final at = _cachedPositionAt;
  if (_cachedPosition != null &&
      at != null &&
      DateTime.now().difference(at) < const Duration(minutes: 1)) {
    return _cachedPosition;
  }
  try {
    final enabled = await Geolocator.isLocationServiceEnabled();
    if (!enabled) return null;
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied && !_askedForLocation) {
      // Ask once per app run: the next search must not ask again after a no.
      _askedForLocation = true;
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return null;
    }
    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 4),
        ),
      );
      _cachedPosition = position;
      _cachedPositionAt = DateTime.now();
      return position;
    } catch (_) {
      return await Geolocator.getLastKnownPosition();
    }
  } catch (_) {
    return null;
  }
}
