class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.createdAt,
    required this.isRead,
    this.type,
    this.requestId,
    this.requestStatus,
  });

  final int id;
  final String title;
  final String body;
  final String createdAt;
  final bool isRead;
  final String? type;
  final String? requestId;

  /// Current status of the blood request this row is about.
  final String? requestStatus;

  /// Shown on the original alert instead of sending another one.
  String? get closedLabel => switch (requestStatus) {
    'CANCELLED' => 'أُلغي هذا الطلب',
    'FULFILLED' => 'تم توفير الدم لهذا الطلب',
    'EXPIRED' => 'انتهى هذا الطلب',
    _ => null,
  };
}

class NotificationPageResult {
  const NotificationPageResult({required this.items, this.nextCursor});

  final List<AppNotification> items;
  final String? nextCursor;
}
