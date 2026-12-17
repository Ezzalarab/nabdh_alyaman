import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nabdh_alyaman/core/locations/locations_loader.dart';
import 'package:nabdh_alyaman/data/models/cached_location_row.dart';
import 'package:nabdh_alyaman/di.dart' as di;
import 'package:nabdh_alyaman/presentation/widgets/locations/state_districts_multi_picker.dart';

class _SlowLoader extends Fake implements LocationsLoader {
  final states = Completer<List<CachedLocationState>>();

  @override
  Future<List<CachedLocationState>> loadStates() => states.future;

  @override
  Future<List<CachedLocationDistrict>> loadDistricts(int stateId) async => [
    const CachedLocationDistrict(districtId: 1, stateId: 1, nameAr: 'المديرية'),
  ];
}

void main() {
  tearDown(() => di.gi.reset());

  testWidgets('both fields stay in place while loading', (tester) async {
    final loader = _SlowLoader();
    di.gi.registerSingleton<LocationsLoader>(loader);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StateDistrictsMultiPicker(
            initialStateId: 1,
            onChanged: (_, _) {},
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsNothing);
    final before = tester.getSize(find.byType(StateDistrictsMultiPicker));

    loader.states.complete([
      const CachedLocationState(stateId: 1, nameAr: 'المحافظة الأولى'),
    ]);
    await tester.pumpAndSettle();

    expect(find.text('المحافظة الأولى'), findsOneWidget);
    expect(tester.getSize(find.byType(StateDistrictsMultiPicker)), before);
  });
}
