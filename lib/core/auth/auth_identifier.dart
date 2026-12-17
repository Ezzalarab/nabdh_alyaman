import 'package:email_validator/email_validator.dart';

import '../digits.dart';
import '../phone.dart';

/// Normalizes [raw] login identifier per backend contract.
/// Phones are sent without `+` (e.g. `967771234567`). Emails lowercase.
/// Arabic-Indic digits from an Arabic keyboard are converted to ASCII first.
String? normalizeAuthIdentifier(String raw) {
  final trimmed = toAsciiDigits(raw.trim());
  if (trimmed.isEmpty) return null;
  if (EmailValidator.validate(trimmed)) {
    return trimmed.toLowerCase();
  }

  return yemenServerPhone(trimmed);
}
