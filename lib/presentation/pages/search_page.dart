import 'package:flutter/material.dart';
import 'package:nabdh_alyaman/presentation/resources/values_manager.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../presentation/resources/color_manageer.dart';
import '../blocs/search/search_bloc.dart';
import '../widgets/search/search_options.dart';
import '../widgets/search/search_result.dart';
import 'blood_request/distress_intro_page.dart';
import 'search_map_page.dart';

class _SearchFilters {
  const _SearchFilters({
    this.bloodType,
    this.stateId,
    this.districtIds = const [],
  });

  final String? bloodType;
  final int? stateId;
  final List<int> districtIds;

  bool get isComplete =>
      bloodType != null && bloodType!.isNotEmpty && stateId != null;
}

_SearchFilters _resolveSearchFilters(SearchState state) {
  if (state is SearchInitial) {
    return _SearchFilters(
      bloodType: state.bloodType,
      stateId: state.stateId,
      districtIds: state.districtIds,
    );
  }
  if (state is SearchLoading) {
    return _SearchFilters(
      bloodType: state.bloodType,
      stateId: state.stateId,
      districtIds: state.districtIds,
    );
  }
  if (state is SearchSuccess) {
    return _SearchFilters(
      bloodType: state.bloodType,
      stateId: state.stateId,
      districtIds: state.districtIds,
    );
  }
  if (state is SearchFailure) {
    return _SearchFilters(
      bloodType: state.bloodType,
      stateId: state.stateId,
      districtIds: state.districtIds,
    );
  }
  return const _SearchFilters();
}

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});
  static const String routeName = 'search';

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  bool _pendingMapOpen = false;

  static const _filtersRequiredMessage =
      'حدّد المحافظة وفصيلة الدم لعرض الخريطة';

  Future<void> _openMap(SearchSuccess state) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (_) => SearchMapPage(
          donors: state.donors,
          nearby: state.nearby,
          selectedBloodType: state.bloodType,
          stateId: state.stateId,
          districtIds: state.districtIds,
        ),
      ),
    );
  }

  void _onMapPressed() {
    final bloc = context.read<SearchBloc>();
    final filters = _resolveSearchFilters(bloc.state);

    if (!filters.isComplete) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text(_filtersRequiredMessage)));
      return;
    }

    final current = bloc.state;
    if (current is SearchSuccess) {
      _openMap(current);
      return;
    }

    setState(() => _pendingMapOpen = true);
    bloc.add(
      SearchRequested(
        bloodType: filters.bloodType,
        stateId: filters.stateId,
        districtIds: filters.districtIds,
      ),
    );
  }

  Future<void> _onDistressPressed() => startDistressFlow(context);

  @override
  Widget build(BuildContext context) {
    return BlocListener<SearchBloc, SearchState>(
      listener: (context, state) {
        if (!_pendingMapOpen) return;
        // Filters changed while waiting: the map request no longer applies.
        if (state is SearchInitial) {
          setState(() => _pendingMapOpen = false);
          return;
        }
        if (state is SearchSuccess) {
          setState(() => _pendingMapOpen = false);
          _openMap(state);
        } else if (state is SearchFailure) {
          setState(() => _pendingMapOpen = false);
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(state.error)));
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: const FittedBox(
            fit: BoxFit.scaleDown,
            child: Text('البحث عن دم'),
          ),
          backgroundColor: ColorManager.primaryBg,
          elevation: 0,
          systemOverlayStyle: const SystemUiOverlayStyle(
            statusBarColor: ColorManager.primaryBg,
          ),
          actions: [
            TextButton.icon(
              onPressed: _onDistressPressed,
              icon: const Icon(Icons.emergency_outlined, size: 20),
              label: const Text('استغاثة'),
            ),
            const SizedBox(width: 8),
          ],
        ),
        backgroundColor: ColorManager.primaryBg,
        body: Column(
          children: <Widget>[
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(top: 10, left: 10, right: 10),
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: const BoxDecoration(
                color: ColorManager.primary,
                borderRadius: BorderRadius.all(Radius.circular(AppRadius.r16)),
              ),
              child: const SearchOptions(),
            ),
            const Expanded(child: SearchResult()),
          ],
        ),
        floatingActionButton: FloatingActionButton(
          backgroundColor: ColorManager.primary,
          foregroundColor: ColorManager.white,
          onPressed: _onMapPressed,
          tooltip: 'الخريطة',
          child: const Icon(Icons.place_outlined),
        ),
      ),
    );
  }
}
