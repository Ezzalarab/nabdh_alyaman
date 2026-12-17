import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nabdh_alyaman/core/error/failures.dart';
import 'package:nabdh_alyaman/core/locations/locations_cache_policy.dart';
import 'package:nabdh_alyaman/core/locations/locations_loader.dart';
import 'package:nabdh_alyaman/data/datasources/local/locations_local_datasource.dart';
import 'package:nabdh_alyaman/data/datasources/remote/locations_remote_datasource.dart';
import 'package:nabdh_alyaman/data/local/drift/app_database.dart';
import 'package:nabdh_alyaman/data/models/cached_location_row.dart';
import 'package:nabdh_alyaman/data/models/locations_tree.dart';

const _row = CachedLocationDistrict(districtId: 1, stateId: 1, nameAr: 'أ');

LocationsTree _tree(String name) => LocationsTree.fromJson([
  {
    'id': 1,
    'nameAr': name,
    'districts': [
      {'id': 1, 'nameAr': name},
    ],
  },
]);

class _Remote extends Fake implements LocationsRemoteDataSource {
  _Remote(this.tree);

  final Future<LocationsTree> Function() tree;
  int treeCalls = 0;

  @override
  Future<LocationsTree> fetchTree() {
    treeCalls++;
    return tree();
  }

  @override
  Future<List<CachedLocationDistrict>> fetchDistricts(int stateId) async =>
      throw NetworkFailure();
}

void main() {
  late AppDatabase db;
  late LocationsLocalDataSource local;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    local = LocationsLocalDataSourceImpl(db);
  });

  tearDown(() => db.close());

  test('a stale cache is returned at once, then replaced', () async {
    await local.replaceDistricts([_row]);
    final reply = Completer<LocationsTree>();
    final loader = LocationsLoader(
      local: local,
      remote: _Remote(() => reply.future),
    );

    // Completes although the server has not answered yet.
    expect((await loader.loadDistricts(1)).single.nameAr, 'أ');

    reply.complete(_tree('ب'));
    await loader.refresh();
    expect((await loader.loadDistricts(1)).single.nameAr, 'ب');
  });

  test('a fresh tree is not fetched again', () async {
    await local.setCacheFetchedAt(
      LocationsCachePolicy.treeKey,
      DateTime.now().toUtc(),
    );
    final remote = _Remote(() async => _tree('ب'));

    await LocationsLoader(local: local, remote: remote).refresh();

    expect(remote.treeCalls, 0);
  });

  test('first run offline serves the bundled list', () async {
    final loader = LocationsLoader(
      local: local,
      remote: _Remote(() async => throw NetworkFailure()),
      bundled: () async => _tree('ج'),
    );

    expect((await loader.loadStates()).single.nameAr, 'ج');
    expect((await loader.loadDistricts(1)).single.nameAr, 'ج');
  });

  test('offline with an empty cache still reports the error', () {
    final loader = LocationsLoader(
      local: local,
      remote: _Remote(() async => throw NetworkFailure()),
    );

    expect(loader.loadDistricts(1), throwsA(isA<NetworkFailure>()));
  });

  test('the shipped list has every governorate with districts', () {
    final tree = LocationsTree.fromJson(
      jsonDecode(File('assets/json/locations.json').readAsStringSync()) as List,
    );

    expect(tree.states.length, greaterThanOrEqualTo(22));
    for (final state in tree.states) {
      expect(tree.districts.any((d) => d.stateId == state.stateId), isTrue);
    }
  });
}
