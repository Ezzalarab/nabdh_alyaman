import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/failures.dart';
import '../../../domain/entities/donor.dart';
import '../../../domain/usecases/profile_use_case.dart';
import '../../widgets/setting/profile_body.dart';

part 'profile_event.dart';
part 'profile_state.dart';

/// Donor profile via REST `GET/PATCH /donors/me`.
class ProfileBloc extends Bloc<ProfileEvent, ProfileState> {
  ProfileBloc({required ProfileUseCase profileUseCase})
    : _profileUseCase = profileUseCase,
      super(ProfileInitial()) {
    on<ProfileLoadRequested>(_onLoad);
    on<ProfileSettingsChanged>(_onSettings);
    on<ProfileBasicDataUpdateSubmitted>(_onBasicData);
    on<ProfileImageUploadRequested>(_onImageUpload);
    on<ProfileResetRequested>(_onReset);
  }

  final ProfileUseCase _profileUseCase;

  /// Bumped on reset so that late replies for the previous account are dropped.
  int _session = 0;

  /// The last donor the server sent, so that a page opened during a refresh
  /// has something to show.
  Donor? get lastDonor => _lastDonor;
  Donor? _lastDonor;

  @override
  void onChange(Change<ProfileState> change) {
    super.onChange(change);
    if (change.nextState case ProfileGetData(:final donors)) {
      _lastDonor = donors;
    }
  }

  void _onReset(ProfileResetRequested event, Emitter<ProfileState> emit) {
    _session++;
    _lastDonor = null;
    emit(ProfileInitial());
  }

  Future<void> _onLoad(
    ProfileLoadRequested event,
    Emitter<ProfileState> emit,
  ) async {
    final session = _session;
    emit(ProfileLoadingBeforFetch());
    final result = await _profileUseCase.call();
    if (session != _session) return;
    result.fold(
      (failure) => emit(ProfileFailure(error: getFailureMessage(failure))),
      (donor) => emit(ProfileGetData(donors: donor)),
    );
  }

  /// A switch was flipped: saved at once, without covering the page. The
  /// page keeps the old value on failure.
  Future<void> _onSettings(
    ProfileSettingsChanged event,
    Emitter<ProfileState> emit,
  ) async {
    final session = _session;
    final result = await _profileUseCase.updateSettings(event.changes);
    if (session != _session) return;
    result.fold(
      (failure) => emit(ProfileFailure(error: getFailureMessage(failure))),
      (donor) => emit(ProfileGetData(donors: donor)),
    );
  }

  Future<void> _onImageUpload(
    ProfileImageUploadRequested event,
    Emitter<ProfileState> emit,
  ) async {
    final session = _session;
    emit(ProfileLoading());
    final result = await _profileUseCase.uploadDonorProfileImage(
      file: event.file,
    );
    if (session != _session) return;
    await result.fold(
      (failure) async {
        emit(ProfileFailure(error: getFailureMessage(failure)));
      },
      (donor) async {
        emit(ProfileGetData(donors: donor));
        emit(ProfileSuccess());
      },
    );
  }

  Future<void> _onBasicData(
    ProfileBasicDataUpdateSubmitted event,
    Emitter<ProfileState> emit,
  ) async {
    final session = _session;
    emit(ProfileLoading());
    final result = await _profileUseCase.callsendBasicDataProfileSectionOne(
      profileLocalData: event.data,
    );
    if (session != _session) return;
    await result.fold(
      (failure) async {
        emit(ProfileFailure(error: getFailureMessage(failure)));
      },
      (_) async {
        emit(ProfileSuccess());
        add(ProfileLoadRequested());
      },
    );
  }
}
