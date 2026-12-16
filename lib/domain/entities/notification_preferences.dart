/// Server-side push preferences (`/notifications/preferences`).
class NotificationPreferences {
  const NotificationPreferences({
    this.sosEnabled = true,
    this.systemEnabled = true,
    this.sosMinUrgency = 'NORMAL',
    this.sosRadiusKm,
    this.quietHoursEnabled = true,
    this.quietStart = '23:00',
    this.quietEnd = '06:00',
    this.sosSnoozedUntil,
    this.suggestReduce = false,
  });

  factory NotificationPreferences.fromJson(Map<String, dynamic> json) {
    final radius = json['sosRadiusKm'];
    return NotificationPreferences(
      sosEnabled: json['sosEnabled'] != false,
      systemEnabled: json['systemEnabled'] != false,
      sosMinUrgency: json['sosMinUrgency']?.toString() ?? 'NORMAL',
      sosRadiusKm: radius is num ? radius.toInt() : null,
      quietHoursEnabled: json['quietHoursEnabled'] != false,
      quietStart: json['quietStart']?.toString() ?? '23:00',
      quietEnd: json['quietEnd']?.toString() ?? '06:00',
      sosSnoozedUntil: DateTime.tryParse(
        json['sosSnoozedUntil']?.toString() ?? '',
      )?.toLocal(),
      suggestReduce: json['suggestReduce'] == true,
    );
  }

  final bool sosEnabled;
  final bool systemEnabled;

  /// NORMAL, HIGH or CRITICAL.
  final String sosMinUrgency;
  final int? sosRadiusKm;
  final bool quietHoursEnabled;

  /// "HH:mm", Yemen time.
  final String quietStart;
  final String quietEnd;
  final DateTime? sosSnoozedUntil;

  /// The server saw several unread distress calls in one day.
  final bool suggestReduce;
}
