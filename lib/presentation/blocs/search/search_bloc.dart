import 'package:flutter/foundation.dart' show listEquals;
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/failures.dart';
import '../../../domain/entities/blood_center.dart';
import '../../../domain/entities/blood_types.dart';
import '../../../domain/entities/donor.dart';
import '../../../domain/usecases/search_centers_uc.dart';
import '../../../domain/usecases/search_donors_uc.dart';

part 'search_event.dart';
part 'search_state.dart';

class SearchBloc extends Bloc<SearchEvent, SearchState> {
  SearchBloc({
    required SearchDonorsUC searchDonorsUC,
    required SearchCentersUC searchCentersUC,
    this.onAreaChosen,
  }) : _searchDonorsUC = searchDonorsUC,
       _searchCentersUC = searchCentersUC,
       super(const SearchInitial()) {
    on<SearchFiltersChanged>(_onFiltersChanged);
    on<SearchRequested>(_onSearchRequested);
    on<SearchTabChanged>(_onTabChanged);
    on<SearchResetRequested>(_onReset);
    on<SearchLoadMoreRequested>(_onLoadMore);
  }

  /// Told the area of every search: a district when one was picked, else the
  /// governorate (the guest's push registration uses it).
  final void Function(int locationId)? onAreaChosen;

  final SearchDonorsUC _searchDonorsUC;
  final SearchCentersUC _searchCentersUC;

  /// Only the latest request may publish its result: a slow reply for older
  /// filters must not replace a newer one.
  int _requestId = 0;

  void _onFiltersChanged(
    SearchFiltersChanged event,
    Emitter<SearchState> emit,
  ) {
    final (bloodType, stateId, districtIds) = _filtersOf(state);
    if (event.bloodType == bloodType &&
        event.stateId == stateId &&
        listEquals(event.districtIds, districtIds)) {
      return;
    }
    _requestId++;
    emit(
      SearchInitial(
        bloodType: event.bloodType,
        stateId: event.stateId,
        districtIds: event.districtIds,
      ),
    );
  }

  static (String?, int?, List<int>) _filtersOf(SearchState state) =>
      switch (state) {
        SearchInitial s => (s.bloodType, s.stateId, s.districtIds),
        SearchLoading s => (s.bloodType, s.stateId, s.districtIds),
        SearchSuccess s => (s.bloodType, s.stateId, s.districtIds),
        SearchFailure s => (s.bloodType, s.stateId, s.districtIds),
        _ => (null, null, const <int>[]),
      };

  void _onReset(SearchResetRequested event, Emitter<SearchState> emit) {
    _requestId++;
    emit(const SearchInitial());
  }

  Future<void> _onSearchRequested(
    SearchRequested event,
    Emitter<SearchState> emit,
  ) async {
    final bloodType = event.bloodType;
    final stateId = event.stateId;
    final districtIds = event.districtIds;
    final requestId = ++_requestId;
    if (bloodType == null || bloodType.isEmpty || stateId == null) {
      emit(
        SearchFailure(
          error: 'يجب تحديد الخيارات المطلوب البحث عنها',
          bloodType: bloodType,
          stateId: stateId,
          districtIds: districtIds,
        ),
      );
      return;
    }

    onAreaChosen?.call(districtIds.length == 1 ? districtIds.first : stateId);
    emit(
      SearchLoading(
        bloodType: bloodType,
        stateId: stateId,
        districtIds: districtIds,
      ),
    );

    final donorsResult = await _searchDonorsUC(
      bloodType: bloodType,
      stateId: stateId,
      districtIds: districtIds,
    );
    if (requestId != _requestId) return;

    await donorsResult.fold(
      (failure) async {
        emit(
          SearchFailure(
            error: getFailureMessage(failure),
            bloodType: bloodType,
            stateId: stateId,
            districtIds: districtIds,
          ),
        );
      },
      (page) async {
        final donors = page.donors;
        final centersResult = await _searchCentersUC(
          stateId: stateId,
          districtIds: districtIds,
        );
        if (requestId != _requestId) return;
        centersResult.fold(
          (failure) => emit(
            SearchFailure(
              error: getFailureMessage(failure),
              bloodType: bloodType,
              stateId: stateId,
              districtIds: districtIds,
            ),
          ),
          (centers) => emit(
            SearchSuccess(
              donors: donors,
              nearby: page.nearby,
              nextCursor: page.nextCursor,
              locationKnown: page.locationKnown,
              typeTotals: page.typeTotals,
              centers: centers,
              // The map shows both the chosen area and the nearby donors.
              stateDonors: [...donors, ...page.nearby],
              // Open on the first compatible group that actually has donors.
              selectedTabIndex: _firstTabWithDonors(bloodType, donors),
              bloodType: bloodType,
              stateId: stateId,
              districtIds: districtIds,
            ),
          ),
        );
      },
    );
  }

  Future<void> _onLoadMore(
    SearchLoadMoreRequested event,
    Emitter<SearchState> emit,
  ) async {
    final current = state;
    if (current is! SearchSuccess ||
        current.loadingMore ||
        current.nextCursor == null) {
      return;
    }
    final requestId = _requestId;
    emit(current.copyWith(loadingMore: true));
    final result = await _searchDonorsUC(
      bloodType: current.bloodType,
      stateId: current.stateId,
      districtIds: current.districtIds,
      cursor: current.nextCursor,
    );
    // A new search started meanwhile: this page belongs to the old one.
    if (requestId != _requestId) return;
    final latest = state;
    if (latest is! SearchSuccess) return;
    result.fold(
      // Keep what is shown; the next scroll to the end tries again.
      (_) => emit(latest.copyWith(loadingMore: false)),
      (page) => emit(
        latest.copyWith(
          donors: [...latest.donors, ...page.donors],
          stateDonors: [...latest.stateDonors, ...page.donors],
          nextCursor: page.nextCursor,
          clearCursor: page.nextCursor == null,
          loadingMore: false,
        ),
      ),
    );
  }

  int _firstTabWithDonors(String bloodType, List<Donor> donors) {
    final types = BloodTypes.canReceiveFrom(bloodType: bloodType);
    final index = types.indexWhere(
      (type) => donors.any((donor) => donor.bloodType == type),
    );
    return index < 0 ? 0 : index;
  }

  void _onTabChanged(SearchTabChanged event, Emitter<SearchState> emit) {
    final current = state;
    if (current is SearchSuccess) {
      emit(current.copyWith(selectedTabIndex: event.tabIndex));
    }
  }
}
