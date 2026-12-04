/// TTL for Drift-cached governorates/districts from `GET /locations`.
class LocationsCachePolicy {
  const LocationsCachePolicy._();

  static const Duration maxAge = Duration(days: 7);

  /// Each governorate's districts age on their own.
  static String districtsKey(int stateId) => 'districts_$stateId';

  static bool isStale(DateTime? fetchedAt) {
    if (fetchedAt == null) return true;
    return DateTime.now().toUtc().difference(fetchedAt.toUtc()) > maxAge;
  }
}
