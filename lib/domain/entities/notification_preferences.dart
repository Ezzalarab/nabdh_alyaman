/// Server-side push preferences (`/notifications/preferences`).
class NotificationPreferences {
  const NotificationPreferences({
    this.sosEnabled = true,
    this.systemEnabled = true,
    this.sosSnoozedUntil,
    this.suggestReduce = false,
  });

  factory NotificationPreferences.fromJson(Map<String, dynamic> json) {
    return NotificationPreferences(
      sosEnabled: json['sosEnabled'] != false,
      systemEnabled: json['systemEnabled'] != false,
      sosSnoozedUntil: DateTime.tryParse(
        json['sosSnoozedUntil']?.toString() ?? '',
      )?.toLocal(),
      suggestReduce: json['suggestReduce'] == true,
    );
  }

  final bool sosEnabled;
  final bool systemEnabled;

  final DateTime? sosSnoozedUntil;

  /// The server saw several unread distress calls in one day.
  final bool suggestReduce;
}
