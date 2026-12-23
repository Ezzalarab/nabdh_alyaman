import 'package:flutter_test/flutter_test.dart';
import 'package:nabdh_alyaman/data/models/center_json_mapper.dart';

void main() {
  test('bloodCenterFromApiJson maps a directory facility payload', () {
    final c = bloodCenterFromApiJson({
      'userId': -7,
      'name': 'مستشفى الثورة',
      'stateId': 100,
      'districtId': 1001,
      'user': {'id': -7, 'phone': '967777000111'},
      'isFacility': true,
      'facility': {
        'id': 7,
        'kind': 'GOVERNMENT',
        'phones': ['967777000111', ' 967777000222 ', ''],
        'hasBloodBank': 'YES',
      },
      'bloodStock': [
        {'bloodType': 'O-', 'quantity': 1},
        {'bloodType': 'A+', 'quantity': 0},
      ],
    });
    expect(c.isFacility, isTrue);
    expect(c.phones, ['967777000111', '967777000222']);
    expect(c.hasBloodBank, 'YES');
    expect(c.phone, '967777000111');
  });

  test('a registered center payload is not a facility', () {
    final c = bloodCenterFromApiJson({
      'userId': 5,
      'name': 'مركز',
      'user': {'id': 5, 'phone': '967777000999'},
      'bloodStock': [],
    });
    expect(c.isFacility, isFalse);
    expect(c.phones, isEmpty);
    expect(c.hasBloodBank, 'UNKNOWN');
  });
}
