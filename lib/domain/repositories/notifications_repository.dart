import 'package:dartz/dartz.dart';

import '../../core/error/failures.dart';
import '../entities/app_notification.dart';
import '../entities/notification_preferences.dart';

abstract class NotificationsRepository {
  Future<Either<Failure, NotificationPageResult>> load({
    String? cursor,
    int? limit,
  });

  Future<Either<Failure, Unit>> markRead(int id);

  Future<Either<Failure, Unit>> markAllRead();

  Future<Either<Failure, int>> unreadCount();

  Future<Either<Failure, NotificationPreferences>> preferences();

  /// [changes] holds only the fields to change, as the API names them.
  Future<Either<Failure, NotificationPreferences>> updatePreferences(
    Map<String, Object?> changes,
  );
}
