import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/error/failures.dart';
import '../../domain/entities/notification_preferences.dart';
import '../../domain/usecases/notifications_use_case.dart';

class NotificationSettingsState extends Equatable {
  const NotificationSettingsState({
    this.preferences,
    this.saving = false,
    this.error,
  });

  /// Null until the first load succeeds.
  final NotificationPreferences? preferences;
  final bool saving;
  final String? error;

  @override
  List<Object?> get props => [preferences, saving, error];
}

class NotificationSettingsCubit extends Cubit<NotificationSettingsState> {
  NotificationSettingsCubit({required NotificationsUseCase useCase})
    : _useCase = useCase,
      super(const NotificationSettingsState());

  final NotificationsUseCase _useCase;

  Future<void> load() => _run(_useCase.preferences);

  Future<void> update(Map<String, Object?> changes) =>
      _run(() => _useCase.updatePreferences(changes));

  Future<void> _run(Future<dynamic> Function() call) async {
    final current = state.preferences;
    emit(NotificationSettingsState(preferences: current, saving: true));
    final result = await call();
    if (isClosed) return;
    result.fold(
      (Failure f) => emit(
        NotificationSettingsState(
          preferences: current,
          error: getFailureMessage(f),
        ),
      ),
      (NotificationPreferences p) =>
          emit(NotificationSettingsState(preferences: p)),
    );
  }
}
