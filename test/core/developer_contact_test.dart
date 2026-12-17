import 'package:flutter_test/flutter_test.dart';
import 'package:nabdh_alyaman/core/content/developer_contact.dart';

void main() {
  centerLinkTests();
  test('the stored whatsapp:// link opens through wa.me with the new text', () {
    final uri = developerContactUri(
      'whatsapp://send?phone=+967714296685&text=إبلاغ عن مشكلة في تطبيق نبض اليمن:\n_____________\n',
    );

    expect(uri.scheme, 'https');
    expect(uri.host, 'wa.me');
    expect(uri.path, '/967714296685');
    expect(
      uri.queryParameters['text'],
      startsWith('السلام عليكم، لدي ملاحظة حول تطبيق نبض اليمن:'),
    );
  });

  test('another link is left as it is', () {
    expect(
      developerContactUri('https://t.me/someone').toString(),
      'https://t.me/someone',
    );
  });
}

void centerLinkTests() {
  group('centerSignupUri', () {
    test('dashboard link wins', () {
      final u = centerSignupUri(
        centerLink: 'https://centers.example.org/join',
        reportLink: 'whatsapp://send?phone=967700000000&text=x',
      );
      expect(u.toString(), 'https://centers.example.org/join');
    });
    test('falls back to the developer chat with a center text', () {
      final u = centerSignupUri(
        centerLink: '',
        reportLink: 'whatsapp://send?phone=967700000000&text=x',
      );
      expect(u.host, 'wa.me');
      expect(u.path, '/967700000000');
      expect(u.queryParameters['text'], contains('مركزنا الطبي'));
    });
  });
}
