import 'package:flutter_test/flutter_test.dart';
import 'package:nabdh_alyaman/data/models/app_config_mapper.dart';
import 'package:nabdh_alyaman/domain/entities/global_app_data.dart';

void main() {
  final mapper = AppConfigMapper();

  test('map_style_url missing falls back to OpenFreeMap', () {
    final data = mapper.toGlobalAppData({'app_name': 'x'});
    expect(data.mapStyleUrl, GlobalAppData.defaultMapStyleUrl);
  });

  test('map_style_url from app-config overrides the default', () {
    const url = 'https://tiles.example.org/styles/bright';
    final data = mapper.toGlobalAppData({'map_style_url': ' $url '});
    expect(data.mapStyleUrl, url);
  });

  test('non-https map_style_url is ignored', () {
    final data = mapper.toGlobalAppData({'map_style_url': 'http://x/style'});
    expect(data.mapStyleUrl, GlobalAppData.defaultMapStyleUrl);
  });
}
