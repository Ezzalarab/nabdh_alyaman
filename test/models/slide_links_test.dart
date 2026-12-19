import 'package:flutter_test/flutter_test.dart';
import 'package:nabdh_alyaman/core/content/tap_link.dart';
import 'package:nabdh_alyaman/data/models/app_config_mapper.dart';

void main() {
  test('only web links open', () {
    expect(tapLink('https://wa.me/967700000000'), isNotNull);
    expect(tapLink(' https://facebook.com/x '), isNotNull);
    for (final bad in ['', 'javascript:alert(1)', 'intent://x', 'file:///a']) {
      expect(tapLink(bad), isNull, reason: bad);
    }
  });

  test('a slide link is found by the shown path', () {
    final data = AppConfigMapper().toGlobalAppData({
      'home_slider': '["blood_heart.png"]',
      'home_slide_links':
          '[{"slide":"blood_heart.png","link":"https://example.org"},'
          '{"slide":"hands-donate.jpg","link":"ftp://example.org"}]',
    });
    expect(data.slideLinks, {data.homeSlides.single: 'https://example.org'});
  });
}
