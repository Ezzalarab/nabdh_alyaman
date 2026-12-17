import 'package:flutter_test/flutter_test.dart';
import 'package:nabdh_alyaman/data/models/donor_search_result.dart';

void main() {
  test('a page carries items, the next cursor and nearby donors', () {
    final page = DonorSearchPageResult.fromJson({
      'items': [
        {'userId': 5, 'fullName': 'أ', 'bloodType': 'O+', 'phone': null},
      ],
      'nextCursor': 4,
      'hasNextPage': true,
      'nearby': [
        {
          'userId': 9,
          'fullName': 'ب',
          'bloodType': 'O+',
          'distanceKm': 12.34,
          'lat': 15.35,
          'lon': 44.21,
        },
      ],
    });
    expect(page.items.single.userId, '5');
    expect(page.nextCursor, 4);
    expect(page.nearby.single.toDonor().neighborhood, '12.3 كم');
    expect(page.nearby.single.toDonor().lat, '15.35');
  });

  test('an old-style list or an empty page still parses', () {
    expect(
      DonorSearchPageResult.fromJson([
        {'userId': 1, 'fullName': 'أ', 'bloodType': 'A+'},
      ]).items,
      hasLength(1),
    );
    final empty = DonorSearchPageResult.fromJson({
      'items': [],
      'nextCursor': null,
    });
    expect(empty.nextCursor, isNull);
    expect(empty.nearby, isEmpty);
  });
}
