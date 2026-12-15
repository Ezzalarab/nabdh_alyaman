import 'dart:convert';

import 'package:dartz/dartz.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/error/failures.dart';
import '../../core/network/network_info.dart';
import '../../data/data_sources/local_data.dart';
import '../../data/datasources/remote/app_config_remote_datasource.dart';
import '../../data/models/app_config_mapper.dart';
import '../../domain/entities/app_update_policy.dart';
import '../../domain/repositories/app_config_repository.dart';

class AppConfigRepositoryImpl implements AppConfigRepository {
  AppConfigRepositoryImpl({
    required this.networkInfo,
    required this.remote,
    this.prefs,
    AppConfigMapper? mapper,
  }) : _mapper = mapper ?? AppConfigMapper();

  final NetworkInfo networkInfo;
  final AppConfigRemoteDataSource remote;
  final AppConfigMapper _mapper;
  final SharedPreferences? prefs;

  static const cacheKey = 'app_config_raw_cache';

  AppConfigBundle _bundleFrom(
    Map<String, dynamic> raw,
    String currentVersion,
  ) => AppConfigBundle(
    data: _mapper.toGlobalAppData(raw),
    updatePolicy: _mapper.parseUpdatePolicy(
      raw,
      currentVersion: currentVersion,
    ),
    raw: raw,
  );

  @override
  Future<AppConfigBundle?> loadCached({required String currentVersion}) async {
    final text = prefs?.getString(cacheKey);
    if (text == null || text.isEmpty) return null;
    try {
      final decoded = jsonDecode(text);
      if (decoded is! Map<String, dynamic> || decoded.isEmpty) return null;
      return _bundleFrom(decoded, currentVersion);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<Either<Failure, AppConfigBundle>> load({
    required String currentVersion,
  }) async {
    if (!await networkInfo.isConnected) {
      return Left(OffLineFailure());
    }
    try {
      final raw = await remote.fetchConfig();
      final bundle = _bundleFrom(raw, currentVersion);
      if (raw.isNotEmpty) {
        try {
          await prefs?.setString(cacheKey, jsonEncode(raw));
        } catch (_) {}
      }
      return Right(bundle);
    } on Failure catch (f) {
      return Left(f);
    } catch (_) {
      return Right(
        AppConfigBundle(
          data: LocalData.initialAppData,
          updatePolicy: AppUpdatePolicy.empty,
          raw: const {},
        ),
      );
    }
  }
}
