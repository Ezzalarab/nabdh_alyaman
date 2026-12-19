import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/failures.dart';
import '../../../domain/entities/app_notification.dart';
import '../../../domain/usecases/notifications_use_case.dart';

part 'notifications_event.dart';
part 'notifications_state.dart';

class NotificationsBloc extends Bloc<NotificationsEvent, NotificationsState> {
  NotificationsBloc({required NotificationsUseCase notificationsUseCase})
    : _useCase = notificationsUseCase,
      super(NotificationsInitial()) {
    on<NotificationsLoadRequested>(_onLoad);
    on<NotificationMarkReadRequested>(_onMarkRead);
    on<NotificationsMarkAllReadRequested>(_onMarkAllRead);
    on<NotificationReceived>(_onReceived);
    on<NotificationsResetRequested>(_onReset);
  }

  final NotificationsUseCase _useCase;

  /// Bumped on reset so that late replies for the previous account are dropped.
  int _session = 0;

  void _onReset(
    NotificationsResetRequested event,
    Emitter<NotificationsState> emit,
  ) {
    _session++;
    emit(NotificationsInitial());
  }

  Future<void> _onLoad(
    NotificationsLoadRequested event,
    Emitter<NotificationsState> emit,
  ) async {
    final session = _session;
    if (!event.append) {
      // A refresh keeps the current list on screen instead of a full loader.
      if (state is! NotificationsLoaded) emit(NotificationsLoading());
    } else if (state is NotificationsLoaded) {
      emit((state as NotificationsLoaded).copyWith(loadingMore: true));
    }

    final result = await _useCase.load(cursor: event.cursor, limit: 20);
    if (session != _session) return;
    result.fold((failure) => _emitError(emit, getFailureMessage(failure)), (
      page,
    ) {
      if (event.append && state is NotificationsLoaded) {
        final current = state as NotificationsLoaded;
        emit(
          NotificationsLoaded(
            items: [...current.items, ...page.items],
            nextCursor: page.nextCursor,
          ),
        );
      } else {
        emit(
          NotificationsLoaded(items: page.items, nextCursor: page.nextCursor),
        );
      }
    });
  }

  Future<void> _onMarkRead(
    NotificationMarkReadRequested event,
    Emitter<NotificationsState> emit,
  ) async {
    final session = _session;
    final result = await _useCase.markRead(event.id);
    if (session != _session) return;
    result.fold((failure) => _emitError(emit, getFailureMessage(failure)), (_) {
      if (state is! NotificationsLoaded) return;
      final current = state as NotificationsLoaded;
      final items = current.items
          .map(
            (n) => n.id == event.id
                ? AppNotification(
                    id: n.id,
                    title: n.title,
                    body: n.body,
                    createdAt: n.createdAt,
                    isRead: true,
                    type: n.type,
                    requestId: n.requestId,
                    requestStatus: n.requestStatus,
                  )
                : n,
          )
          .toList(growable: false);
      emit(current.copyWith(items: items));
    });
  }

  Future<void> _onMarkAllRead(
    NotificationsMarkAllReadRequested event,
    Emitter<NotificationsState> emit,
  ) async {
    final session = _session;
    final result = await _useCase.markAllRead();
    if (session != _session) return;
    result.fold(
      (failure) => _emitError(emit, getFailureMessage(failure)),
      (_) => add(NotificationsLoadRequested()),
    );
  }

  /// Keeps an already loaded list and reports the error once; only a first
  /// load with nothing to show becomes [NotificationsFailure].
  void _emitError(Emitter<NotificationsState> emit, String message) {
    final current = state;
    if (current is NotificationsLoaded) {
      emit(current.copyWith(loadingMore: false, actionError: message));
    } else {
      emit(NotificationsFailure(message));
    }
  }

  void _onReceived(
    NotificationReceived event,
    Emitter<NotificationsState> emit,
  ) {
    // The server list is the truth; refresh it only if it is on screen already,
    // otherwise the page loads it when opened.
    if (state is NotificationsLoaded) add(NotificationsLoadRequested());
  }
}
