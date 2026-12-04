import 'package:flutter_test/flutter_test.dart';
import 'package:nabdh_alyaman/core/error/failures.dart';
import 'package:nabdh_alyaman/core/locations/locations_loader.dart';
import 'package:nabdh_alyaman/data/datasources/local/locations_local_datasource.dart';
import 'package:nabdh_alyaman/data/datasources/remote/locations_remote_datasource.dart';
import 'package:nabdh_alyaman/data/models/cached_location_row.dart';

const _row = CachedLocationDistrict(districtId: 1, stateId: 1, nameAr: 'أ');

/// A cache that holds one district and is always older than the TTL.
class _StaleLocal extends Fake implements LocationsLocalDataSource {
  List<CachedLocationDistrict> districts = [_row];
  final askedKeys = <String>[];

  @override
  Future<List<CachedLocationDistrict>> getDistrictsForState(
    int stateId,
  ) async => districts;

  @override
  Future<DateTime?> cacheFetchedAt(String key) async {
    askedKeys.add(key);
    return DateTime.utc(2000);
  }
}

class _OfflineRemote extends Fake implements LocationsRemoteDataSource {
  @override
  Future<List<CachedLocationDistrict>> fetchDistricts(int stateId) async =>
      throw NetworkFailure();
}

void main() {
  test('offline refresh falls back to the stale cache (A9)', () async {
    final local = _StaleLocal();
    final loader = LocationsLoader(local: local, remote: _OfflineRemote());

    expect(await loader.loadDistricts(1), [_row]);
    expect(local.askedKeys, ['districts_1']);
  });

  test('offline with an empty cache still reports the error', () {
    final loader = LocationsLoader(
      local: _StaleLocal()..districts = [],
      remote: _OfflineRemote(),
    );

    expect(loader.loadDistricts(1), throwsA(isA<NetworkFailure>()));
  });
}
