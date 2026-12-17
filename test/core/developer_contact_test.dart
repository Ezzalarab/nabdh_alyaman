import 'package:flutter_test/flutter_test.dart';
import 'package:nabdh_alyaman/core/content/developer_contact.dart';

void main() {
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
