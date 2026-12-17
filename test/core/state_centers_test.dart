import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nabdh_alyaman/core/locations/state_centers.dart';

void main() {
  test('every governorate has a centre inside Yemen', () {
    final centers = StateCenters.fromJson(
      jsonDecode(File('assets/json/state_centers.json').readAsStringSync())
          as Map<String, dynamic>,
    );
    final states =
        (jsonDecode(File('assets/json/locations.json').readAsStringSync())
                as List)
            .cast<Map<String, dynamic>>();

    for (final s in states) {
      final c = centers.of(s['id'] as int);
      expect(c, isNotNull, reason: s['nameAr'] as String);
      expect(c!.latitude, inInclusiveRange(12, 19));
      expect(c.longitude, inInclusiveRange(42, 55));
    }
    expect(centers.of(null), isNull);
  });
}
