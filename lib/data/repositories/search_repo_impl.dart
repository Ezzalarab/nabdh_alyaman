import 'package:dartz/dartz.dart';

import '../../core/error/failures.dart';
import '../../core/locations/locations_loader.dart';
import '../../core/network/network_info.dart';
import '../../data/datasources/remote/search_remote_datasource.dart';
import '../../domain/entities/blood_center.dart';
import '../../domain/entities/donor_point.dart';
import '../../domain/entities/donors_page.dart';
import '../../domain/repositories/search_repo.dart';

class SearchRepoImpl implements SearchRepo {
  SearchRepoImpl({
    required this.networkInfo,
    required this.remote,
    required this.locations,
  });

  final NetworkInfo networkInfo;
  final SearchRemoteDataSource remote;
  final LocationsLoader locations;

  @override
  Future<Either<Failure, DonorsPage>> searchDonors({
    required String bloodType,
    required int stateId,
    List<int> districtIds = const [],
    int? cursor,
  }) async {
    if (!await networkInfo.isConnected) {
      return Left(OffLineFailure());
    }
    try {
      // Nearby donors are asked for on the first page only.
      final position = cursor == null ? await tryCurrentPosition() : null;
      // The user's explicit governorate/districts always win; the server adds
      // donors from nearby areas separately.
      final page = await remote.searchDonorsManual(
        bloodType: bloodType,
        stateId: stateId,
        districtIds: districtIds,
        includeCompatible: true,
        cursor: cursor,
        lat: position?.latitude,
        lon: position?.longitude,
      );
      final names = await _districtNames(stateId);
      final donors = page.items
          .map((r) => r.toDonor(districtName: names[r.districtId]))
          .toList();
      // Donors whose phone is visible come first: they can be reached now.
      donors.sort((a, b) {
        final ap = a.phone.trim().isNotEmpty ? 0 : 1;
        final bp = b.phone.trim().isNotEmpty ? 0 : 1;
        return ap.compareTo(bp);
      });
      return Right(
        DonorsPage(
          donors: donors,
          nextCursor: page.nextCursor,
          typeTotals: page.typeTotals,
          nearby: page.nearby.map((r) => r.toDonor()).toList(),
          locationKnown: cursor != null || position != null,
        ),
      );
    } on Failure catch (f) {
      return Left(f);
    } catch (_) {
      return Left(UnknownFailure());
    }
  }

  @override
  Future<Either<Failure, MapDonors>> mapDonors({
    required String bloodType,
    required int stateId,
    List<int> districtIds = const [],
  }) => _guard(
    () => remote.mapDonors(
      bloodType: bloodType,
      stateId: stateId,
      districtIds: districtIds,
    ),
  );

  @override
  Future<Either<Failure, List<String>>> donorPhones(String donorId) =>
      _guard(() => remote.donorPhones(donorId));

  Future<Either<Failure, T>> _guard<T>(Future<T> Function() call) async {
    if (!await networkInfo.isConnected) {
      return Left(OffLineFailure());
    }
    try {
      return Right(await call());
    } on Failure catch (f) {
      return Left(f);
    } catch (_) {
      return Left(UnknownFailure());
    }
  }

  Future<Map<int, String>> _districtNames(int stateId) async {
    try {
      final rows = await locations.loadDistricts(stateId);
      return {for (final d in rows) d.districtId: d.nameAr};
    } catch (_) {
      return const {};
    }
  }

  @override
  Future<Either<Failure, bool>> reportDonor({
    required String donorId,
    required String reason,
    String? details,
  }) async {
    if (!await networkInfo.isConnected) {
      return Left(OffLineFailure());
    }
    try {
      return Right(
        await remote.reportDonor(
          donorId: donorId,
          reason: reason,
          details: details,
        ),
      );
    } on Failure catch (f) {
      return Left(f);
    } catch (_) {
      return Left(UnknownFailure());
    }
  }

  @override
  Future<Either<Failure, List<BloodCenter>>> searchCenters({
    required int stateId,
    List<int> districtIds = const [],
  }) async {
    if (!await networkInfo.isConnected) {
      return Left(OffLineFailure());
    }
    try {
      final position = await tryCurrentPosition();
      // The centers endpoint takes one district: ask for one, or for the
      // whole governorate and filter here when several were picked.
      final centers = await remote.fetchCenters(
        stateId: stateId,
        districtId: districtIds.length == 1 ? districtIds.first : null,
        lat: position?.latitude,
        lon: position?.longitude,
      );
      if (districtIds.length > 1) {
        return Right(
          centers
              .where(
                (c) =>
                    c.districtId == null || districtIds.contains(c.districtId),
              )
              .toList(),
        );
      }
      return Right(centers);
    } on Failure catch (f) {
      return Left(f);
    } catch (_) {
      return Left(UnknownFailure());
    }
  }
}
