import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/entities/blood_types.dart';
import '../../blocs/search/search_bloc.dart';
import '../forms/my_dropdown_button_form_field.dart';
import '../locations/state_districts_multi_picker.dart';
import 'search_filters_store.dart';

class SearchOptions extends StatefulWidget {
  const SearchOptions({super.key});

  @override
  State<SearchOptions> createState() => _SearchOptionsState();
}

class _SearchOptionsState extends State<SearchOptions> {
  String? _bloodType;
  int? _stateId;
  List<int> _districtIds = const [];

  @override
  void initState() {
    super.initState();
    // The bloc outlives this page: show the filters its results belong to.
    final state = context.read<SearchBloc>().state;
    final (bloodType, stateId, districtIds) = switch (state) {
      SearchInitial s => (s.bloodType, s.stateId, s.districtIds),
      SearchLoading s => (s.bloodType, s.stateId, s.districtIds),
      SearchSuccess s => (s.bloodType, s.stateId, s.districtIds),
      SearchFailure s => (s.bloodType, s.stateId, s.districtIds),
      _ => (null, null, const <int>[]),
    };
    if (bloodType == null && stateId == null) {
      // Fresh session: restore the last filters and search right away.
      final saved = SearchFiltersStore.load();
      _bloodType = saved.bloodType;
      _stateId = saved.stateId;
      _districtIds = saved.districtIds;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _filtersChanged();
        _maybeSearch();
      });
    } else {
      _bloodType = bloodType;
      _stateId = stateId;
      _districtIds = districtIds;
    }
  }

  void _filtersChanged() {
    SearchFiltersStore.save(
      bloodType: _bloodType,
      stateId: _stateId,
      districtIds: _districtIds,
    );
    context.read<SearchBloc>().add(
      SearchFiltersChanged(
        bloodType: _bloodType,
        stateId: _stateId,
        districtIds: _districtIds,
      ),
    );
  }

  void _maybeSearch() {
    if (_bloodType == null || _stateId == null) return;
    context.read<SearchBloc>().add(
      SearchRequested(
        bloodType: _bloodType,
        stateId: _stateId,
        districtIds: _districtIds,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Compact fields: the filters must not take half of the screen.
    return Theme(
      data: theme.copyWith(
        inputDecorationTheme: theme.inputDecorationTheme.copyWith(
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 12,
          ),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 12),
            child: StateDistrictsMultiPicker(
              initialStateId: _stateId,
              initialDistrictIds: _districtIds,
              onChanged: (stateId, districtIds) {
                setState(() {
                  _stateId = stateId;
                  _districtIds = districtIds;
                });
                _filtersChanged();
                _maybeSearch();
              },
            ),
          ),
          const SizedBox(height: 10),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 12),
            child: MyDropdownButtonFormField(
              hint: "فصيلة دم المحتاج",
              value: _bloodType,
              items: BloodTypes.bloodTypes,
              icon: const Icon(Icons.bloodtype_outlined),
              onChange: (value) {
                setState(() => _bloodType = value);
                _filtersChanged();
                _maybeSearch();
              },
            ),
          ),
        ],
      ),
    );
  }
}
