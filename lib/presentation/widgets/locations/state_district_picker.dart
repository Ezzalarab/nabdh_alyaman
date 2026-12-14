import 'package:flutter/material.dart';
import 'package:nabdh_alyaman/presentation/resources/theme_manager.dart';
import 'package:fluttertoast/fluttertoast.dart';

import '../../../core/locations/locations_loader.dart';
import '../../../data/models/cached_location_row.dart';
import '../../../di.dart' as di;
import '../../resources/values_manager.dart';

/// Governorate + district dropdowns backed by `/locations` API (and local cache).
class StateDistrictPicker extends StatefulWidget {
  const StateDistrictPicker({
    super.key,
    this.initialStateId,
    this.initialDistrictId,
    this.sideBySide = false,
    required this.onStateChanged,
    required this.onDistrictChanged,
  });

  final int? initialStateId;
  final int? initialDistrictId;

  /// Governorate and district on one row (used where vertical space is tight).
  final bool sideBySide;
  final ValueChanged<int?> onStateChanged;
  final ValueChanged<int?> onDistrictChanged;

  @override
  State<StateDistrictPicker> createState() => _StateDistrictPickerState();
}

class _StateDistrictPickerState extends State<StateDistrictPicker> {
  List<CachedLocationState> _states = [];
  List<CachedLocationDistrict> _districts = [];
  int? _stateId;
  int? _districtId;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _stateId = widget.initialStateId;
    _districtId = widget.initialDistrictId;
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
  }

  Future<void> _bootstrap() async {
    await _loadStates();
    if (_stateId != null) {
      await _loadDistricts(_stateId!, notify: false);
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _loadStates() async {
    try {
      final rows = await di.gi<LocationsLoader>().loadStates();
      if (mounted) setState(() => _states = rows);
    } catch (_) {
      if (mounted) {
        Fluttertoast.showToast(msg: 'تعذّر تحميل المحافظات');
      }
    }
  }

  Future<void> _loadDistricts(int stateId, {bool notify = true}) async {
    List<CachedLocationDistrict> list;
    try {
      list = await di.gi<LocationsLoader>().loadDistricts(stateId);
    } catch (_) {
      if (mounted && stateId == _stateId) {
        Fluttertoast.showToast(msg: 'تعذّر تحميل المديريات');
      }
      return;
    }
    // A late reply for a governorate the user has since left.
    if (!mounted || stateId != _stateId) return;
    setState(() => _districts = list);
    if (notify) {
      widget.onStateChanged(_stateId);
      widget.onDistrictChanged(_districtId);
    }
  }

  Future<void> _onState(int? id) async {
    setState(() {
      _stateId = id;
      _districtId = null;
      _districts = [];
    });
    widget.onStateChanged(id);
    widget.onDistrictChanged(null);
    if (id == null) return;
    await _loadDistricts(id);
  }

  InputDecoration _decoration(String hint) => InputDecoration(hintText: hint);

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: AppPadding.p12),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    final stateField = DropdownButtonFormField<int>(
      borderRadius: kDropdownRadius,
      elevation: 3,
      menuMaxHeight: 320,
      icon: const Icon(Icons.keyboard_arrow_down_rounded),
      isExpanded: true,
      // ignore: deprecated_member_use
      value: _states.any((s) => s.stateId == _stateId) ? _stateId : null,
      decoration: _decoration('المحافظة'),
      items: _states
          .map(
            (s) => DropdownMenuItem(
              value: s.stateId,
              child: Text(s.nameAr, overflow: TextOverflow.ellipsis),
            ),
          )
          .toList(),
      onChanged: _onState,
      validator: (v) => v == null ? 'يُرجى اختيار المحافظة' : null,
    );
    final districtField = DropdownButtonFormField<int>(
      borderRadius: kDropdownRadius,
      elevation: 3,
      menuMaxHeight: 320,
      icon: const Icon(Icons.keyboard_arrow_down_rounded),
      isExpanded: true,
      // ignore: deprecated_member_use
      value: _districts.any((d) => d.districtId == _districtId)
          ? _districtId
          : null,
      decoration: _decoration('المديرية'),
      items: _districts
          .map(
            (d) => DropdownMenuItem(
              value: d.districtId,
              child: Text(d.nameAr, overflow: TextOverflow.ellipsis),
            ),
          )
          .toList(),
      onChanged: (v) {
        setState(() => _districtId = v);
        widget.onDistrictChanged(v);
      },
      validator: (v) => v == null ? 'يُرجى اختيار المديرية' : null,
    );
    if (widget.sideBySide) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: stateField),
          const SizedBox(width: AppSize.s8),
          Expanded(child: districtField),
        ],
      );
    }
    return Column(
      children: [
        stateField,
        const SizedBox(height: AppSize.s14),
        districtField,
      ],
    );
  }
}
