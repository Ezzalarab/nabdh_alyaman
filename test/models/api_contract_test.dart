import 'package:flutter_test/flutter_test.dart';
import 'package:nabdh_alyaman/core/auth/auth_response_parser.dart';
import 'package:nabdh_alyaman/core/content/slide_image_resolver.dart';
import 'package:nabdh_alyaman/data/models/center_json_mapper.dart';
import 'package:nabdh_alyaman/data/models/center_profile_dto.dart';
import 'package:nabdh_alyaman/data/models/donor_profile_dto.dart';

/// Shapes returned by the backend (see backend openapi.json).
void main() {
  test('center: bloodStock list, user.phone and location names', () {
    final json = {
      'userId': 7,
      'name': 'Center',
      'stateId': 100,
      'districtId': 1001,
      'locationId': 1001,
      'lastUpdate': '2026-11-27T10:00:00.000Z',
      'user': {'id': 7, 'phone': '967711111111'},
      'state': {'id': 100, 'nameAr': 'أمانة العاصمة'},
      'district': {'id': 1001, 'nameAr': 'معين'},
      'location': {'id': 1001, 'nameAr': 'معين'},
      'bloodStock': [
        {'bloodType': 'A+', 'quantity': 5},
        {'bloodType': 'O-', 'quantity': 2},
      ],
    };
    final c = bloodCenterFromApiJson(json);
    expect(c.aPlus, 5);
    expect(c.oMinus, 2);
    expect(c.bPlus, 0);
    expect(c.phone, '967711111111');
    expect(c.state, 'أمانة العاصمة');
    expect(c.district, 'معين');
    expect(c.lastUpdate, '2026-11-27T10:00:00.000Z');
    expect(CenterProfileDto.fromJson(json).centerId, 7);
  });

  test('refresh response without refreshToken keeps the stored one', () {
    final r = parseAuthTokensResult(
      {
        'accessToken': 'new-access',
        'user': {'id': 1, 'role': 'DONOR', 'phone': '967700000000'},
      },
      fallbackRefreshToken: 'old-refresh',
    );
    expect(r.accessToken, 'new-access');
    expect(r.refreshToken, 'old-refresh');
  });

  test('donor birthDate ISO date-time is shown as date only', () {
    final dto = DonorProfileDto.fromJson({
      'userId': 1,
      'fullName': 'x',
      'bloodType': 'O+',
      'birthDate': '1990-05-01T00:00:00.000Z',
    });
    expect(dto.birthDate, '1990-05-01');
  });

  test('migrated slide names map to bundled assets, numeric ids to files', () {
    const r = SlideImageResolver();
    expect(r.isAssetPath(r.resolve('blood_heart.png')), isTrue);
    expect(r.isNetworkUrl(r.resolve('42')), isTrue);
  });
}
