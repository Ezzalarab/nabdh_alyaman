import 'donor.dart';

/// One page of a manual search, with the extra donors from nearby areas.
class DonorsPage {
  const DonorsPage({
    required this.donors,
    this.nextCursor,
    this.nearby = const [],
    this.locationKnown = true,
    this.typeTotals = const {},
  });

  /// First page only: donors of each blood type in the whole chosen area.
  final Map<String, int> typeTotals;

  /// Donors of the chosen governorate and districts.
  final List<Donor> donors;

  /// Pass back to get the next page; null on the last page.
  final int? nextCursor;

  /// Donors outside the chosen area but close to the searcher, nearest first.
  /// Only on the first page, and only when the area had too few donors.
  final List<Donor> nearby;

  /// False when the phone's position was not available, so nearby donors
  /// could not be asked for.
  final bool locationKnown;
}
