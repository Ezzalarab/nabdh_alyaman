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
  })  : _searchDonorsUC = searchDonorsUC,
        _searchCentersUC = searchCentersUC,
        super(const SearchInitial()) {
    on<SearchFiltersChanged>(_onFiltersChanged);
    on<SearchRequested>(_onSearchRequested);
    on<SearchTabChanged>(_onTabChanged);
    on<SearchResetRequested>(_onReset);
  }

  final SearchDonorsUC _searchDonorsUC;
  final SearchCentersUC _searchCentersUC;

  /// Only the latest request may publish its result: a slow reply for older
  /// filters must not replace a newer one.
  int _requestId = 0;

  void _onFiltersChanged(SearchFiltersChanged event, Emitter<SearchState> emit) {
    final selected = (event.bloodType, event.stateId, event.districtId);
    if (selected == _filtersOf(state)) return;
    _requestId++;
    emit(SearchInitial(
      bloodType: event.bloodType,
      stateId: event.stateId,
      districtId: event.districtId,
    ));
  }

  static (String?, int?, int?) _filtersOf(SearchState state) => switch (state) {
        SearchInitial s => (s.bloodType, s.stateId, s.districtId),
        SearchLoading s => (s.bloodType, s.stateId, s.districtId),
        SearchSuccess s => (s.bloodType, s.stateId, s.districtId),
        SearchFailure s => (s.bloodType, s.stateId, s.districtId),
        _ => (null, null, null),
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
    final districtId = event.districtId;
    final requestId = ++_requestId;
    if (bloodType == null ||
        bloodType.isEmpty ||
        stateId == null ||
        districtId == null) {
      emit(SearchFailure(
        error: 'يجب تحديد الخيارات المطلوب البحث عنها',
        bloodType: bloodType,
        stateId: stateId,
        districtId: districtId,
      ));
      return;
    }

    emit(SearchLoading(
      bloodType: bloodType,
      stateId: stateId,
      districtId: districtId,
    ));

    final donorsResult = await _searchDonorsUC(
      bloodType: bloodType,
      stateId: stateId,
      districtId: districtId,
    );
    if (requestId != _requestId) return;

    await donorsResult.fold(
      (failure) async {
        emit(SearchFailure(
          error: getFailureMessage(failure),
          bloodType: bloodType,
          stateId: stateId,
          districtId: districtId,
        ));
      },
      (donors) async {
        final centersResult = await _searchCentersUC(
          stateId: stateId,
          districtId: districtId,
        );
        if (requestId != _requestId) return;
        centersResult.fold(
          (failure) => emit(SearchFailure(
                error: getFailureMessage(failure),
                bloodType: bloodType,
                stateId: stateId,
                districtId: districtId,
              )),
          (centers) => emit(SearchSuccess(
            donors: donors,
            centers: centers,
            stateDonors: donors,
            // Open on the first compatible group that actually has donors.
            selectedTabIndex: _firstTabWithDonors(bloodType, donors),
            bloodType: bloodType,
            stateId: stateId,
            districtId: districtId,
          )),
        );
      },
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
