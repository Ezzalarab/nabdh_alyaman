import 'package:equatable/equatable.dart';

import 'auth_session.dart';

/// What the server knows about a Google user who has no account yet.
class GoogleProfileDraft extends Equatable {
  const GoogleProfileDraft({
    required this.registrationToken,
    required this.email,
    this.fullName,
  });

  /// Short-lived (30 minutes); sent back with the profile.
  final String registrationToken;
  final String email;
  final String? fullName;

  @override
  List<Object?> get props => [registrationToken, email, fullName];
}

sealed class GoogleSignInOutcome extends Equatable {
  const GoogleSignInOutcome();

  @override
  List<Object?> get props => [];
}

class GoogleSignedIn extends GoogleSignInOutcome {
  const GoogleSignedIn(this.session);
  final AuthenticatedSession session;

  @override
  List<Object?> get props => [session];
}

class GoogleNeedsProfile extends GoogleSignInOutcome {
  const GoogleNeedsProfile(this.draft);
  final GoogleProfileDraft draft;

  @override
  List<Object?> get props => [draft];
}

class GoogleSignInCancelled extends GoogleSignInOutcome {
  const GoogleSignInCancelled();
}

/// Body of `POST /auth/google/complete`.
class GoogleProfileParams {
  const GoogleProfileParams({
    required this.registrationToken,
    required this.phone,
    required this.fullName,
    required this.bloodType,
    required this.stateId,
    required this.districtId,
    this.areaText = '',
    this.lat,
    this.lon,
  });

  final String registrationToken;
  final String phone;
  final String fullName;
  final String bloodType;
  final int stateId;
  final int districtId;
  final String areaText;
  final double? lat;
  final double? lon;

  Map<String, dynamic> toJson() => {
    'registrationToken': registrationToken,
    'phone': phone,
    'fullName': fullName,
    'bloodType': bloodType,
    'stateId': stateId,
    'districtId': districtId,
    'locationId': districtId,
    if (areaText.isNotEmpty) 'areaText': areaText,
    'lat': ?lat,
    'lon': ?lon,
  };
}
