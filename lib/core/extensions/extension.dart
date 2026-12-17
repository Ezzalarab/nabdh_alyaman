import '../phone.dart';

extension ExtString on String {
  bool get isValidName {
    final nameRegExp = RegExp(
      r"^\s*([A-Za-z]{1,}([\.,] |[-']| ))+[A-Za-z]+\.?\s*$",
    );
    return nameRegExp.hasMatch(this);
  }

  /// Any accepted spelling of a Yemeni mobile (with or without 967 or 0).
  bool get isValidPhone => isYemenPhone(this);

  bool get isValidEmail {
    final phoneRegExp = RegExp(
      r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
    );
    return phoneRegExp.hasMatch(this);
  }
}

extension BloodTypeDisplay on String {
  /// Blood groups ("A+") are Latin text; in an RTL paragraph the trailing
  /// "+"/"-" would flip to the front ("+A"). A trailing LRM keeps them in place.
  String get bloodLtr => '$this‎';
}
