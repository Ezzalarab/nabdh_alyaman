import 'package:nabdh_alyaman/domain/entities/claim.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nabdh_alyaman/core/auth/auth_identifier.dart';
import 'package:nabdh_alyaman/core/content/slide_image_resolver.dart';
import 'package:nabdh_alyaman/core/phone.dart';

void main() {
  group('yemenLocalPhone', () {
    for (final input in [
      '771234567',
      '0771234567',
      '967771234567',
      '+967771234567',
      '00967771234567',
      '+967 77 123 4567',
      '٧٧١٢٣٤٥٦٧',
      '077-123-4567',
    ]) {
      test('accepts $input', () => expect(yemenLocalPhone(input), '771234567'));
    }
    for (final input in ['', '12345', '671234567', '9677712345', 'abc']) {
      test('rejects "$input"', () => expect(yemenLocalPhone(input), isNull));
    }
  });

  test('the server form has 967 and no plus', () {
    expect(yemenServerPhone('+967771234567'), '967771234567');
    expect(yemenServerPhone('0771234567'), '967771234567');
  });

  test('login identifiers use the same function', () {
    expect(normalizeAuthIdentifier('0771234567'), '967771234567');
    expect(normalizeAuthIdentifier('Ab@Example.com'), 'ab@example.com');
    expect(normalizeAuthIdentifier('nonsense'), isNull);
  });

  test('slides: unknown bundled names and repeats are dropped', () {
    const r = SlideImageResolver();
    final out = r.resolveAll([
      'blood_heart.png',
      'emergency-call.png',
      'blood_heart.png',
      'hands-donate.jpg',
    ]);
    expect(out.length, 2);
  });
}

void claimEmailCodeTests() {
  test('claim complete carries emailCode only with a new email', () {
    const withCode = ClaimCompleteParams(
      identifier: '967771234567',
      password: 'secret12',
      fullName: 'أ',
      bloodType: 'O+',
      email: 'a@x.com',
      emailCode: '123456',
    );
    expect(withCode.toJson()['emailCode'], '123456');
    const noEmail = ClaimCompleteParams(
      identifier: '967771234567',
      password: 'secret12',
      fullName: 'أ',
      bloodType: 'O+',
      emailCode: '123456',
    );
    expect(noEmail.toJson().containsKey('emailCode'), isFalse);
    expect(noEmail.toJson().containsKey('gender'), isFalse);
  });
}
