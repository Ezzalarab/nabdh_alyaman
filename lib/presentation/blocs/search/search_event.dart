part of 'search_bloc.dart';

abstract class SearchEvent extends Equatable {
  const SearchEvent();

  @override
  List<Object?> get props => [];
}

/// Carries the whole current selection; a null field means "not chosen".
class SearchFiltersChanged extends SearchEvent {
  const SearchFiltersChanged({
    this.bloodType,
    this.stateId,
    this.districtIds = const [],
  });

  final String? bloodType;
  final int? stateId;

  /// Empty = every district of [stateId].
  final List<int> districtIds;

  @override
  List<Object?> get props => [bloodType, stateId, districtIds];
}

class SearchRequested extends SearchEvent {
  const SearchRequested({
    this.bloodType,
    this.stateId,
    this.districtIds = const [],
  });

  final String? bloodType;
  final int? stateId;

  /// Empty = every district of [stateId].
  final List<int> districtIds;

  @override
  List<Object?> get props => [bloodType, stateId, districtIds];
}

/// Drops results and filters, e.g. after sign out.
class SearchResetRequested extends SearchEvent {
  const SearchResetRequested();
}

class SearchTabChanged extends SearchEvent {
  const SearchTabChanged(this.tabIndex);

  final int tabIndex;

  @override
  List<Object?> get props => [tabIndex];
}

/// The list was scrolled to its end: fetch the next page of donors.
class SearchLoadMoreRequested extends SearchEvent {
  const SearchLoadMoreRequested();
}
