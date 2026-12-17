import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../data/datasources/local/locations_local_datasource.dart';
import '../../data/datasources/remote/locations_remote_datasource.dart';
import '../../data/models/cached_location_row.dart';
import '../../data/models/locations_tree.dart';
import 'locations_cache_policy.dart';

/// Cache-first locations; the network only ever updates the cache.
class LocationsLoader {
  LocationsLoader({
    required LocationsLocalDataSource local,
    required LocationsRemoteDataSource remote,
    Future<LocationsTree> Function()? bundled,
  }) : _local = local,
       _remote = remote,
       _bundled = bundled;

  final LocationsLocalDataSource _local;
  final LocationsRemoteDataSource _remote;
  final Future<LocationsTree> Function()? _bundled;

  Future<void>? _refreshing;
  Future<void>? _seeding;

  /// Cached rows are returned at once, however old; a stale cache is replaced
  /// in the background and shows on the next read.
  Future<List<CachedLocationState>> loadStates() async {
    await _seed();
    final cached = await _local.getStates();
    if (cached.isEmpty) {
      final rows = await _remote.fetchStates();
      if (rows.isNotEmpty) await _local.replaceStates(rows);
      return rows;
    }
    unawaited(refresh());
    return cached;
  }

  Future<List<CachedLocationDistrict>> loadDistricts(int stateId) async {
    await _seed();
    final cached = await _local.getDistrictsForState(stateId);
    if (cached.isEmpty) {
      final rows = await _remote.fetchDistricts(stateId);
      if (rows.isNotEmpty) await _local.replaceDistricts(rows);
      return rows;
    }
    unawaited(refresh());
    return cached;
  }

  /// Replaces the whole cache from the server when it is older than the TTL.
  /// Never throws: the cached rows stay usable.
  Future<void> refresh() =>
      _refreshing ??= _refresh().whenComplete(() => _refreshing = null);

  Future<void> _refresh() async {
    try {
      await _seed();
      final fetchedAt = await _local.cacheFetchedAt(
        LocationsCachePolicy.treeKey,
      );
      if (!LocationsCachePolicy.isStale(fetchedAt)) return;
      await _store(await _remote.fetchTree());
      await _local.setCacheFetchedAt(
        LocationsCachePolicy.treeKey,
        DateTime.now().toUtc(),
      );
    } catch (e) {
      debugPrint('locations refresh failed: $e');
    }
  }

  Future<void> _store(LocationsTree tree) async {
    if (tree.states.isEmpty) return;
    await _local.replaceStates(tree.states);
    await _local.replaceDistricts(tree.districts);
  }

  /// First run: fills an empty cache from the list shipped with the app, so
  /// the fields work before any network reply.
  Future<void> _seed() => _seeding ??= _fillFromBundle();

  Future<void> _fillFromBundle() async {
    final bundled = _bundled;
    if (bundled == null) return;
    try {
      if ((await _local.getStates()).isNotEmpty) return;
      await _store(await bundled());
    } catch (e) {
      debugPrint('bundled locations failed: $e');
    }
  }
}
