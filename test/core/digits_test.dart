import 'package:flutter_test/flutter_test.dart';
import 'package:nabdh_alyaman/core/auth/auth_identifier.dart';
import 'package:nabdh_alyaman/core/digits.dart';

void main() {
  test('converts Arabic-Indic and Persian digits to ASCII', () {
    expect(toAsciiDigits('٠١٢٣٤٥٦٧٨٩'), '0123456789');
    expect(toAsciiDigits('۰۱۲۳۴۵۶۷۸۹'), '0123456789');
    expect(toAsciiDigits('abc 12'), 'abc 12');
  });

  test('normalizes a phone typed with Arabic digits', () {
    expect(normalizeAuthIdentifier('٧٧١٢٣٤٥٦٧'), '967771234567');
  });
}
