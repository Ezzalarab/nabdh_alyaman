import 'cached_location_row.dart';

/// Every governorate with its districts, as `/locations/tree` and the bundled
/// `assets/json/locations.json` send them.
class LocationsTree {
  const LocationsTree({required this.states, required this.districts});

  final List<CachedLocationState> states;
  final List<CachedLocationDistrict> districts;

  factory LocationsTree.fromJson(List<dynamic> json) {
    final states = <CachedLocationState>[];
    final districts = <CachedLocationDistrict>[];
    for (final s in json.cast<Map<String, dynamic>>()) {
      final stateId = s['id'] as int;
      states.add(
        CachedLocationState(stateId: stateId, nameAr: s['nameAr'] as String),
      );
      for (final d in (s['districts'] as List).cast<Map<String, dynamic>>()) {
        districts.add(
          CachedLocationDistrict(
            districtId: d['id'] as int,
            stateId: stateId,
            nameAr: d['nameAr'] as String,
          ),
        );
      }
    }
    return LocationsTree(states: states, districts: districts);
  }
}
