import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:maplibre_gl/maplibre_gl.dart';

/// Rough centre of each governorate, where a map starts when the user's own
/// position is not known. Keyed by the server's governorate id.
class StateCenters {
  StateCenters(this._centers);

  final Map<int, LatLng> _centers;

  /// Middle of Yemen: used when nothing else is known.
  static const yemen = LatLng(15.5, 46.5);

  static Future<StateCenters> load({AssetBundle? bundle}) async {
    final raw = await (bundle ?? rootBundle).loadString(
      'assets/json/state_centers.json',
    );
    return StateCenters.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  factory StateCenters.fromJson(Map<String, dynamic> json) => StateCenters({
    for (final e in json.entries)
      int.parse(e.key): LatLng(
        (e.value as List)[0] as double,
        (e.value as List)[1] as double,
      ),
  });

  LatLng? of(int? stateId) => stateId == null ? null : _centers[stateId];

  int get length => _centers.length;
}
