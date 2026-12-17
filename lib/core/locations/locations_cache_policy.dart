/// TTL for Drift-cached governorates/districts from `GET /locations`.
class LocationsCachePolicy {
  const LocationsCachePolicy._();

  static const Duration maxAge = Duration(days: 7);

  /// When the whole tree last came from the server.
  static const String treeKey = 'tree';

  /// Each governorate's districts age on their own.
  static String districtsKey(int stateId) => 'districts_$stateId';

  static bool isStale(DateTime? fetchedAt) {
    if (fetchedAt == null) return true;
    return DateTime.now().toUtc().difference(fetchedAt.toUtc()) > maxAge;
  }
}
