import 'package:shared_preferences/shared_preferences.dart';

import '../../../di.dart' as di;

/// Remembers the last search filters between sessions.
class SearchFiltersStore {
  static const _bloodType = 'search.bloodType';
  static const _stateId = 'search.stateId';
  static const _districtIds = 'search.districtIds';

  static SharedPreferences get _prefs => di.gi<SharedPreferences>();

  static ({String? bloodType, int? stateId, List<int> districtIds}) load() {
    final p = _prefs;
    return (
      bloodType: p.getString(_bloodType),
      stateId: p.getInt(_stateId),
      districtIds: (p.getStringList(_districtIds) ?? const [])
          .map(int.tryParse)
          .whereType<int>()
          .toList(),
    );
  }

  static void save({String? bloodType, int? stateId, List<int>? districtIds}) {
    final p = _prefs;
    bloodType == null
        ? p.remove(_bloodType)
        : p.setString(_bloodType, bloodType);
    stateId == null ? p.remove(_stateId) : p.setInt(_stateId, stateId);
    p.setStringList(
      _districtIds,
      (districtIds ?? const []).map((e) => e.toString()).toList(),
    );
  }
}
