import '../../../core/phone.dart';
import '../../resources/constatns.dart';
import '../../resources/strings_manager.dart';

/// Field checks shared by the sign-up page and the Google complete-profile page.
abstract final class RegistrationValidators {
  static String? phone(String? v) =>
      isYemenPhone(v) ? null : AppStrings.signUpPhoneValidator;

  static String? name(String? v) => ((v ?? '').trim().length < minCharsOfName)
      ? AppStrings.signUpNameValidator
      : null;

  static String? bloodType(String? v) =>
      v == null ? AppStrings.signUpBloodTypeValidator : null;

  static String? area(String? v) {
    if ((v ?? '').trim().length > 80) {
      return 'المنطقة طويلة (80 حرفًا كحد أقصى)';
    }
    return null;
  }
}
