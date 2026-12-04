import '../../data/datasources/local/locations_local_datasource.dart';
import '../../data/datasources/remote/locations_remote_datasource.dart';
import '../../data/models/cached_location_row.dart';
import 'locations_cache_policy.dart';

/// Cache-first locations with optional network refresh when stale or empty.
class LocationsLoader {
  LocationsLoader({
    required LocationsLocalDataSource local,
    required LocationsRemoteDataSource remote,
  })  : _local = local,
        _remote = remote;

  final LocationsLocalDataSource _local;
  final LocationsRemoteDataSource _remote;

  /// Falls back to the cached rows, however old, when the refresh fails.
  Future<List<CachedLocationState>> loadStates() async {
    final cached = await _local.getStates();
    final fetchedAt = await _local.cacheFetchedAt('locations');
    if (cached.isNotEmpty && !LocationsCachePolicy.isStale(fetchedAt)) {
      return cached;
    }
    try {
      final rows = await _remote.fetchStates();
      if (rows.isEmpty) return cached;
      await _local.replaceStates(rows);
      return rows;
    } catch (_) {
      if (cached.isNotEmpty) return cached;
      rethrow;
    }
  }

  Future<List<CachedLocationDistrict>> loadDistricts(int stateId) async {
    final cached = await _local.getDistrictsForState(stateId);
    final fetchedAt = await _local.cacheFetchedAt(
      LocationsCachePolicy.districtsKey(stateId),
    );
    if (cached.isNotEmpty && !LocationsCachePolicy.isStale(fetchedAt)) {
      return cached;
    }
    try {
      final rows = await _remote.fetchDistricts(stateId);
      if (rows.isEmpty) return cached;
      await _local.replaceDistricts(rows);
      return rows;
    } catch (_) {
      if (cached.isNotEmpty) return cached;
      rethrow;
    }
  }
}
