import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/entities/blood_types.dart';
import '../../blocs/search/search_bloc.dart';
import '../forms/my_dropdown_button_form_field.dart';
import '../locations/state_district_picker.dart';

class SearchOptions extends StatefulWidget {
  const SearchOptions({super.key});

  @override
  State<SearchOptions> createState() => _SearchOptionsState();
}

class _SearchOptionsState extends State<SearchOptions> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  String? _bloodType;
  int? _stateId;
  int? _districtId;

  @override
  void initState() {
    super.initState();
    // The bloc outlives this page: show the filters its results belong to.
    final state = context.read<SearchBloc>().state;
    final (bloodType, stateId, districtId) = switch (state) {
      SearchInitial s => (s.bloodType, s.stateId, s.districtId),
      SearchLoading s => (s.bloodType, s.stateId, s.districtId),
      SearchSuccess s => (s.bloodType, s.stateId, s.districtId),
      SearchFailure s => (s.bloodType, s.stateId, s.districtId),
      _ => (null, null, null),
    };
    _bloodType = bloodType;
    _stateId = stateId;
    _districtId = districtId;
  }

  void _filtersChanged() {
    context.read<SearchBloc>().add(
      SearchFiltersChanged(
        bloodType: _bloodType,
        stateId: _stateId,
        districtId: _districtId,
      ),
    );
  }

  void _maybeSearch() {
    if (_bloodType == null || _stateId == null || _districtId == null) return;
    context.read<SearchBloc>().add(
      SearchRequested(
        bloodType: _bloodType,
        stateId: _stateId,
        districtId: _districtId,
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
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 12),
              child: StateDistrictPicker(
                sideBySide: true,
                initialStateId: _stateId,
                initialDistrictId: _districtId,
                onStateChanged: (id) {
                  setState(() {
                    if (id != _stateId) _districtId = null;
                    _stateId = id;
                  });
                  _filtersChanged();
                },
                onDistrictChanged: (id) {
                  setState(() => _districtId = id);
                  _filtersChanged();
                  _maybeSearch();
                },
              ),
            ),
            const SizedBox(height: 8),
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
      ),
    );
  }
}
