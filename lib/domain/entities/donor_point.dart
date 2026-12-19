/// A donor on the map.
class DonorPoint {
  const DonorPoint({
    required this.id,
    required this.lat,
    required this.lon,
    required this.name,
    required this.bloodType,
    this.phone = '',
    this.secondaryPhone = '',
    this.hasPhone = false,
  });

  final String id;
  final double lat;
  final double lon;
  final String name;
  final String bloodType;

  /// Empty until asked for when [hasPhone] is true.
  final String phone;
  final String secondaryPhone;
  final bool hasPhone;
}

/// Every donor of the searched area that has a position, and how many match.
class MapDonors {
  const MapDonors({required this.points, required this.total});

  final List<DonorPoint> points;
  final int total;
}
