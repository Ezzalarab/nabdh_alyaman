import 'package:flutter/material.dart';
import 'package:nabdh_alyaman/presentation/resources/theme_manager.dart';
import 'package:fluttertoast/fluttertoast.dart';

import '../../../core/locations/locations_loader.dart';
import '../../../data/models/cached_location_row.dart';
import '../../../di.dart' as di;
import '../../resources/color_manageer.dart';
import '../../resources/values_manager.dart';

/// Governorate dropdown + a districts field that defaults to "all districts"
/// and opens a multi-select sheet. An empty selection means every district.
class StateDistrictsMultiPicker extends StatefulWidget {
  const StateDistrictsMultiPicker({
    super.key,
    this.initialStateId,
    this.initialDistrictIds = const [],
    required this.onChanged,
  });

  final int? initialStateId;
  final List<int> initialDistrictIds;
  final void Function(int? stateId, List<int> districtIds) onChanged;

  @override
  State<StateDistrictsMultiPicker> createState() =>
      _StateDistrictsMultiPickerState();
}

class _StateDistrictsMultiPickerState extends State<StateDistrictsMultiPicker> {
  List<CachedLocationState> _states = [];
  List<CachedLocationDistrict> _districts = [];
  int? _stateId;
  List<int> _districtIds = [];

  @override
  void initState() {
    super.initState();
    _stateId = widget.initialStateId;
    _districtIds = List.of(widget.initialDistrictIds);
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
  }

  Future<void> _bootstrap() async {
    try {
      final rows = await di.gi<LocationsLoader>().loadStates();
      if (mounted) setState(() => _states = rows);
    } catch (_) {
      Fluttertoast.showToast(msg: 'تعذّر تحميل المحافظات');
    }
    if (_stateId != null) await _loadDistricts(_stateId!);
  }

  Future<void> _loadDistricts(int stateId) async {
    try {
      final list = await di.gi<LocationsLoader>().loadDistricts(stateId);
      if (!mounted || stateId != _stateId) return;
      setState(() => _districts = list);
    } catch (_) {
      if (mounted && stateId == _stateId) {
        Fluttertoast.showToast(msg: 'تعذّر تحميل المديريات');
      }
    }
  }

  Future<void> _onState(int? id) async {
    setState(() {
      _stateId = id;
      _districtIds = [];
      _districts = [];
    });
    widget.onChanged(id, const []);
    if (id != null) await _loadDistricts(id);
  }

  String get _districtsLabel {
    if (_districtIds.isEmpty) return 'كل المديريات';
    final names = _districts
        .where((d) => _districtIds.contains(d.districtId))
        .map((d) => d.nameAr)
        .toList();
    if (names.length == 1) return names.first;
    return '${_districtIds.length} مديريات';
  }

  Future<void> _pickDistricts() async {
    if (_stateId == null || _districts.isEmpty) return;
    final result = await showModalBottomSheet<List<int>>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: ColorManager.white,
      builder: (_) =>
          _DistrictsSheet(districts: _districts, selected: _districtIds),
    );
    if (result == null || !mounted) return;
    setState(() => _districtIds = result);
    widget.onChanged(_stateId, result);
  }

  @override
  Widget build(BuildContext context) {
    final stateField = DropdownButtonFormField<int>(
      // Items grow with the text size instead of clipping it.
      itemHeight: null,
      borderRadius: kDropdownRadius,
      elevation: 3,
      menuMaxHeight: 320,
      icon: const Icon(Icons.keyboard_arrow_down_rounded),
      isExpanded: true,
      // ignore: deprecated_member_use
      value: _states.any((s) => s.stateId == _stateId) ? _stateId : null,
      decoration: const InputDecoration(hintText: 'المحافظة'),
      items: _states
          .map(
            (s) => DropdownMenuItem(
              value: s.stateId,
              child: Text(s.nameAr, overflow: TextOverflow.ellipsis),
            ),
          )
          .toList(),
      // The chosen name shrinks rather than being cut.
      selectedItemBuilder: (_) => _states
          .map(
            (s) => FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(s.nameAr),
            ),
          )
          .toList(),
      onChanged: _onState,
    );
    final enabled = _stateId != null && _districts.isNotEmpty;
    final districtsField = InkWell(
      borderRadius: BorderRadius.circular(AppRadius.r10),
      onTap: enabled ? _pickDistricts : null,
      child: InputDecorator(
        decoration: InputDecoration(
          enabled: enabled,
          suffixIcon: const Icon(Icons.arrow_drop_down),
        ),
        // Shrinks rather than cutting "all districts" on narrow screens.
        child: SizedBox(
          height: MediaQuery.textScalerOf(context).scale(24),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              _districtsLabel,
              style: TextStyle(
                color: enabled ? ColorManager.darkGrey : ColorManager.grey,
              ),
            ),
          ),
        ),
      ),
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: stateField),
        const SizedBox(width: AppSize.s8),
        Expanded(child: districtsField),
      ],
    );
  }
}

class _DistrictsSheet extends StatefulWidget {
  const _DistrictsSheet({required this.districts, required this.selected});

  final List<CachedLocationDistrict> districts;
  final List<int> selected;

  @override
  State<_DistrictsSheet> createState() => _DistrictsSheetState();
}

class _DistrictsSheetState extends State<_DistrictsSheet> {
  late final Set<int> _selected = widget.selected.toSet();
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final visible = widget.districts
        .where((d) => d.nameAr.contains(_query.trim()))
        .toList();
    final all = _selected.isEmpty;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.7,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: TextField(
                  onChanged: (v) => setState(() => _query = v),
                  decoration: const InputDecoration(
                    hintText: 'ابحث عن مديرية',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
              ),
              CheckboxListTile(
                value: all,
                onChanged: (_) => setState(_selected.clear),
                title: const Text('كل المديريات'),
                controlAffinity: ListTileControlAffinity.leading,
                activeColor: ColorManager.primary,
              ),
              const Divider(height: 1),
              Expanded(
                child: ListView.builder(
                  itemCount: visible.length,
                  itemBuilder: (_, i) {
                    final d = visible[i];
                    return CheckboxListTile(
                      value: _selected.contains(d.districtId),
                      onChanged: (v) => setState(() {
                        v == true
                            ? _selected.add(d.districtId)
                            : _selected.remove(d.districtId);
                      }),
                      title: Text(d.nameAr),
                      controlAffinity: ListTileControlAffinity.leading,
                      activeColor: ColorManager.primary,
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(
                      context,
                      // Every district ticked = same as "all".
                      _selected.length == widget.districts.length
                          ? <int>[]
                          : _selected.toList(),
                    ),
                    child: Text(
                      all
                          ? 'بحث في كل المديريات'
                          : 'بحث في ${_selected.length} مديريات',
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
