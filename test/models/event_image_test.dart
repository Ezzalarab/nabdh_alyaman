import 'package:flutter_test/flutter_test.dart';
import 'package:nabdh_alyaman/core/config/app_config.dart';
import 'package:nabdh_alyaman/data/models/app_config_mapper.dart';

void main() {
  String imageOf(String raw) => AppConfigMapper()
      .toGlobalAppData({
        'home_events': [
          {'title': 't', 'image': raw},
        ],
      })
      .eventsCardsData
      .single
      .image;

  test('a web link stays as it is', () {
    expect(imageOf('https://a.com/i.png'), 'https://a.com/i.png');
  });

  test('a number is an uploaded file', () {
    expect(imageOf(' 12 '), '${AppConfig.apiBaseUrl}/files/12');
  });

  test('a bundled name is an asset, and empty stays empty', () {
    expect(imageOf('blood_heart.png'), startsWith('assets/'));
    expect(imageOf(''), '');
  });
}
