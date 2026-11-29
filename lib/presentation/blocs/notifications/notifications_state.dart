part of 'notifications_bloc.dart';

sealed class NotificationsState {}

final class NotificationsInitial extends NotificationsState {}

final class NotificationsLoading extends NotificationsState {}

final class NotificationsLoaded extends NotificationsState {
  NotificationsLoaded({
    required this.items,
    this.nextCursor,
    this.loadingMore = false,
    this.actionError,
  });

  final List<AppNotification> items;
  final String? nextCursor;
  final bool loadingMore;

  /// One-time error (load more, refresh or mark read failed) shown as a
  /// SnackBar while the list stays on screen. Not carried over by [copyWith].
  final String? actionError;

  NotificationsLoaded copyWith({
    List<AppNotification>? items,
    String? nextCursor,
    bool? loadingMore,
    String? actionError,
  }) {
    return NotificationsLoaded(
      items: items ?? this.items,
      nextCursor: nextCursor ?? this.nextCursor,
      loadingMore: loadingMore ?? this.loadingMore,
      actionError: actionError,
    );
  }
}

final class NotificationsFailure extends NotificationsState {
  NotificationsFailure(this.message);

  final String message;
}
