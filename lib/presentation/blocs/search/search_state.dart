part of 'search_bloc.dart';

abstract class SearchState {
  const SearchState();
}

class SearchInitial extends SearchState {
  const SearchInitial({
    this.bloodType,
    this.stateId,
    this.districtIds = const [],
  });

  final String? bloodType;
  final int? stateId;
  final List<int> districtIds;
}

class SearchLoading extends SearchState {
  const SearchLoading({
    required this.bloodType,
    required this.stateId,
    required this.districtIds,
  });

  final String bloodType;
  final int stateId;
  final List<int> districtIds;
}

class SearchSuccess extends SearchState {
  const SearchSuccess({
    required this.donors,
    required this.centers,
    required this.stateDonors,
    required this.selectedTabIndex,
    required this.bloodType,
    required this.stateId,
    required this.districtIds,
    this.nearby = const [],
    this.nextCursor,
    this.locationKnown = true,
    this.loadingMore = false,
    this.typeTotals = const {},
  });

  /// Donors of each blood type in the whole chosen area (all pages).
  final Map<String, int> typeTotals;
  final List<Donor> donors;

  int countOf(String type) =>
      typeTotals[type] ?? donors.where((d) => d.bloodType == type).length;

  /// Donors from areas near the searcher, when the chosen one had too few.
  final List<Donor> nearby;

  /// Null on the last page.
  final int? nextCursor;
  final bool locationKnown;
  final bool loadingMore;
  final List<BloodCenter> centers;
  final List<Donor> stateDonors;
  final int selectedTabIndex;
  final String bloodType;
  final int stateId;
  final List<int> districtIds;

  SearchSuccess copyWith({
    List<Donor>? donors,
    List<BloodCenter>? centers,
    List<Donor>? stateDonors,
    int? selectedTabIndex,
    String? bloodType,
    int? stateId,
    List<int>? districtIds,
    List<Donor>? nearby,
    int? nextCursor,
    bool clearCursor = false,
    bool? loadingMore,
  }) {
    return SearchSuccess(
      nearby: nearby ?? this.nearby,
      nextCursor: clearCursor ? null : (nextCursor ?? this.nextCursor),
      locationKnown: locationKnown,
      typeTotals: typeTotals,
      loadingMore: loadingMore ?? this.loadingMore,
      donors: donors ?? this.donors,
      centers: centers ?? this.centers,
      stateDonors: stateDonors ?? this.stateDonors,
      selectedTabIndex: selectedTabIndex ?? this.selectedTabIndex,
      bloodType: bloodType ?? this.bloodType,
      stateId: stateId ?? this.stateId,
      districtIds: districtIds ?? this.districtIds,
    );
  }
}

class SearchFailure extends SearchState {
  const SearchFailure({
    required this.error,
    this.bloodType,
    this.stateId,
    this.districtIds = const [],
  });

  final String error;
  final String? bloodType;
  final int? stateId;
  final List<int> districtIds;
}
