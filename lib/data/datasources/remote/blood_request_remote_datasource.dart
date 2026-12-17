import 'package:dio/dio.dart';

import '../../../core/error/failures.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/api_exception_mapper.dart';
import '../../../domain/entities/blood_request.dart';
import '../../models/blood_request_mapper.dart';

abstract class BloodRequestRemoteDataSource {
  Future<BloodRequest> create(BloodRequestCreateParams params);

  Future<BloodRequestPageResult> fetchList({
    String? bloodType,
    int? stateId,
    String? cursor,
    int? limit,
  });

  Future<List<BloodRequest>> fetchMine();
  Future<BloodRequest> fetchById(String id);

  Future<BloodRequest> updateStatus({
    required String id,
    required String status,
  });

  Future<String> contactPhone(String id);

  /// يعيد `true` إن كان المستخدم قد أبلغ عن الطلب سابقًا.
  Future<bool> report({
    required String id,
    required String reason,
    String? details,
  });
}

class BloodRequestRemoteDataSourceImpl implements BloodRequestRemoteDataSource {
  BloodRequestRemoteDataSourceImpl(this._api);

  final ApiClient _api;

  BloodRequest _mapSingle(dynamic data) {
    if (data is Map<String, dynamic>) {
      return bloodRequestFromApiJson(data);
    }
    if (data is Map) {
      final map = Map<String, dynamic>.from(data);
      final inner = map['bloodRequest'] ?? map['request'] ?? map['data'];
      if (inner is Map) {
        return bloodRequestFromApiJson(Map<String, dynamic>.from(inner));
      }
      return bloodRequestFromApiJson(map);
    }
    throw WrongDataFailure();
  }

  @override
  Future<BloodRequest> create(BloodRequestCreateParams params) async {
    try {
      final body = <String, dynamic>{
        'bloodType': params.bloodType,
        'locationId': params.locationId,
        'hospitalName': params.hospitalName,
        'lat': params.lat,
        'lon': params.lon,
        'sharePhone': params.sharePhone,
        'urgency': params.urgency,
        if (params.patientName != null && params.patientName!.trim().isNotEmpty)
          'patientName': params.patientName!.trim(),
      };
      final res = await _api.post<dynamic>(
        ApiEndpoints.bloodRequests,
        data: body,
      );
      if (res.statusCode != 201 && res.statusCode != 200) {
        throw WrongDataFailure();
      }
      return _mapSingle(res.data);
    } on DioException catch (e) {
      throw mapDioExceptionToFailure(e);
    }
  }

  @override
  Future<BloodRequestPageResult> fetchList({
    String? bloodType,
    int? stateId,
    String? cursor,
    int? limit,
  }) async {
    try {
      final res = await _api.get<dynamic>(
        ApiEndpoints.bloodRequests,
        queryParameters: {
          if (bloodType != null && bloodType.isNotEmpty) 'bloodType': bloodType,
          'stateId': ?stateId,
          if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
          'limit': ?limit,
        },
      );
      if (res.statusCode != 200) throw WrongDataFailure();
      final data = res.data;
      final items = extractBloodRequestItems(
        data,
      ).map(bloodRequestFromApiJson).toList();
      return BloodRequestPageResult(
        items: items,
        nextCursor: bloodRequestNextCursor(data),
      );
    } on DioException catch (e) {
      throw mapDioExceptionToFailure(e);
    }
  }

  @override
  Future<List<BloodRequest>> fetchMine() async {
    try {
      final res = await _api.get<dynamic>(
        ApiEndpoints.bloodRequestsMy,
        queryParameters: {'limit': 50},
      );
      if (res.statusCode != 200) throw WrongDataFailure();
      return extractBloodRequestItems(
        res.data,
      ).map(bloodRequestFromApiJson).toList();
    } on DioException catch (e) {
      throw mapDioExceptionToFailure(e);
    }
  }

  @override
  Future<BloodRequest> fetchById(String id) async {
    try {
      final res = await _api.get<dynamic>(ApiEndpoints.bloodRequestById(id));
      if (res.statusCode != 200) throw WrongDataFailure();
      return _mapSingle(res.data);
    } on DioException catch (e) {
      throw mapDioExceptionToFailure(e);
    }
  }

  @override
  Future<BloodRequest> updateStatus({
    required String id,
    required String status,
  }) async {
    try {
      final res = await _api.patch<dynamic>(
        ApiEndpoints.bloodRequestStatus(id),
        data: {'status': status},
      );
      if (res.statusCode != 200) throw WrongDataFailure();
      return _mapSingle(res.data);
    } on DioException catch (e) {
      throw mapDioExceptionToFailure(e);
    }
  }

  @override
  Future<bool> report({
    required String id,
    required String reason,
    String? details,
  }) async {
    try {
      final trimmed = details?.trim();
      final res = await _api.post<dynamic>(
        ApiEndpoints.bloodRequestReport(id),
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
  Future<String> contactPhone(String id) async {
    try {
      final res = await _api.get<dynamic>(ApiEndpoints.bloodRequestContact(id));
      final phone = res.data is Map ? (res.data as Map)['phone'] : null;
      if (phone is! String || phone.isEmpty) throw WrongDataFailure();
      return phone;
    } on DioException catch (e) {
      throw mapDioExceptionToFailure(e);
    }
  }
}
