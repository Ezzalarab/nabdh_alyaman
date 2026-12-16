import 'package:dartz/dartz.dart';
import 'package:nabdh_alyaman/core/error/failures.dart';
import 'package:nabdh_alyaman/domain/entities/app_notification.dart';
import 'package:nabdh_alyaman/domain/entities/notification_preferences.dart';
import 'package:nabdh_alyaman/domain/repositories/notifications_repository.dart';

class FakeNotificationsRepository implements NotificationsRepository {
  NotificationPageResult page = const NotificationPageResult(items: []);
  NotificationPreferences prefs = const NotificationPreferences();
  int unread = 0;
  int loads = 0;
  final List<int> read = [];
  final List<Map<String, Object?>> updates = [];
  Failure? failure;

  Either<Failure, T> _reply<T>(T value) =>
      failure == null ? Right(value) : Left(failure!);

  @override
  Future<Either<Failure, NotificationPageResult>> load({
    String? cursor,
    int? limit,
  }) async {
    loads++;
    return _reply(page);
  }

  @override
  Future<Either<Failure, Unit>> markRead(int id) async {
    read.add(id);
    return _reply(unit);
  }

  @override
  Future<Either<Failure, Unit>> markAllRead() async => _reply(unit);

  @override
  Future<Either<Failure, int>> unreadCount() async => _reply(unread);

  @override
  Future<Either<Failure, NotificationPreferences>> preferences() async =>
      _reply(prefs);

  @override
  Future<Either<Failure, NotificationPreferences>> updatePreferences(
    Map<String, Object?> changes,
  ) async {
    updates.add(changes);
    return _reply(prefs);
  }
}
