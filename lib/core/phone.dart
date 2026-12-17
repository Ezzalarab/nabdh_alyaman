import 'digits.dart';

/// The one place that understands a Yemeni mobile number typed by a person.
///
/// Accepted (spaces, dashes and Arabic digits are ignored):
/// `771234567`, `0771234567`, `967771234567`, `+967771234567`,
/// `00967771234567`. Anything else is not a phone.
///
/// Returns the 9 local digits (`771234567`) or null.
String? yemenLocalPhone(String? raw) {
  if (raw == null) return null;
  var d = toAsciiDigits(raw.trim()).replaceAll(RegExp(r'[^\d]'), '');
  if (d.startsWith('00967')) {
    d = d.substring(5);
  } else if (d.startsWith('967')) {
    d = d.substring(3);
  }
  if (d.length == 10 && d.startsWith('0')) d = d.substring(1);
  return RegExp(r'^7\d{8}$').hasMatch(d) ? d : null;
}

/// The form the server stores and expects: `967771234567` (no `+`).
String? yemenServerPhone(String? raw) {
  final local = yemenLocalPhone(raw);
  return local == null ? null : '967$local';
}

bool isYemenPhone(String? raw) => yemenLocalPhone(raw) != null;
