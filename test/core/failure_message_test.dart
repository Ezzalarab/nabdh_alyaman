import 'package:flutter_test/flutter_test.dart';
import 'package:nabdh_alyaman/core/error/failures.dart';

void main() {
  test('the English OTP error from the API is shown in Arabic', () {
    expect(
      getFailureMessage(
        ValidationFailure(message: 'OTP is invalid or expired'),
      ),
      'الرمز غير صحيح أو انتهت صلاحيته',
    );
  });

  test('an Arabic server message is kept', () {
    expect(
      getFailureMessage(ValidationFailure(message: 'الرمز خاطئ')),
      'الرمز خاطئ',
    );
  });
}
