part of 'profile_bloc.dart';

abstract class ProfileEvent {}

class ProfileLoadRequested extends ProfileEvent {}

/// Drops the signed-out account's data.
class ProfileResetRequested extends ProfileEvent {}

/// One or more visibility switches, by API field name.
class ProfileSettingsChanged extends ProfileEvent {
  ProfileSettingsChanged(this.changes);
  final Map<String, Object?> changes;
}

class ProfileBasicDataUpdateSubmitted extends ProfileEvent {
  ProfileBasicDataUpdateSubmitted(this.data);
  final ProfileLocalData data;
}

class ProfileImageUploadRequested extends ProfileEvent {
  ProfileImageUploadRequested(this.file);
  final File file;
}
