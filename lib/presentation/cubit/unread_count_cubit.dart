import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/usecases/notifications_use_case.dart';

/// Number on the home-page bell.
class UnreadCountCubit extends Cubit<int> {
  UnreadCountCubit({required NotificationsUseCase useCase})
    : _useCase = useCase,
      super(0);

  final NotificationsUseCase _useCase;
  int _session = 0;

  Future<void> refresh() async {
    final session = _session;
    final result = await _useCase.unreadCount();
    if (session != _session || isClosed) return;
    // Offline or failed: keep the last number.
    result.fold((_) {}, emit);
  }

  void reset() {
    _session++;
    emit(0);
  }
}
