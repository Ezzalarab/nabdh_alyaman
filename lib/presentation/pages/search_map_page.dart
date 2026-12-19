import '../../core/extensions/extension.dart';
// ignore_for_file: public_member_api_docs, sort_constructors_first, depend_on_referenced_packages
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

import '../../di.dart' as di;
import '../../domain/entities/blood_types.dart';
import '../../domain/entities/donor.dart';
import '../../domain/entities/donor_point.dart';
import '../../domain/entities/global_app_data.dart';
import '../../domain/repositories/search_repo.dart';
import '../blocs/app_config/app_config_bloc.dart';
import '../resources/color_manageer.dart';
import '../widgets/common/loading_widget.dart';

class SearchMapPage extends StatelessWidget {
  const SearchMapPage({
    super.key,
    required this.donors,
    required this.nearby,
    required this.selectedBloodType,
    this.stateId,
    this.districtIds = const [],
  });

  /// The lists the results screen shows. The map asks the server for every
  /// donor of the same area (the list is paged), and uses these if it cannot.
  final List<Donor> donors;
  final List<Donor> nearby;
  final String selectedBloodType;
  final int? stateId;
  final List<int> districtIds;

  static const String routeName = 'search_map';

  @override
  Widget build(BuildContext context) {
    return _SearchMapView(
      donors: donors,
      nearby: nearby,
      selectedBloodType: selectedBloodType,
      stateId: stateId,
      districtIds: districtIds,
    );
  }
}

class _SearchMapView extends StatefulWidget {
  const _SearchMapView({
    required this.donors,
    required this.nearby,
    required this.selectedBloodType,
    required this.stateId,
    required this.districtIds,
  });

  final List<Donor> donors;
  final List<Donor> nearby;
  final String selectedBloodType;
  final int? stateId;
  final List<int> districtIds;

  @override
  State<_SearchMapView> createState() => _SearchMapViewState();
}

class _SearchMapViewState extends State<_SearchMapView> {
  final UrlLauncherPlatform _launcher = UrlLauncherPlatform.instance;
  LatLng _centre = _yemen;
  bool _hasPosition = false;
  double _zoom = 5.5;

  /// Shown when neither the user nor any donor has a position.
  static const _yemen = LatLng(15.5, 46.5);
  List<DonorPoint> _points = [];

  /// Positions are rounded to about a kilometre, so donors share places: one
  /// marker per place, with the number of donors on it.
  List<List<DonorPoint>> _groups = [];

  static List<List<DonorPoint>> _groupByPlace(List<DonorPoint> points) {
    final places = <(double, double), List<DonorPoint>>{};
    for (final p in points) {
      places.putIfAbsent((p.lat, p.lon), () => []).add(p);
    }
    return places.values.toList(growable: false);
  }

  /// Donors of the compatible types in the results (with or without a
  /// position): the map's counter is measured against this.
  int _totalDonors = 0;
  bool _loading = true;
  String? _error;
  int _styleIndex = 0;

  static const _styles = [
    ('تفصيلي', 'https://tiles.openfreemap.org/styles/liberty'),
    ('مبسّط', 'https://tiles.openfreemap.org/styles/bright'),
    ('فاتح', 'https://tiles.openfreemap.org/styles/positron'),
  ];

  @override
  void initState() {
    super.initState();
    _loadMap();
  }

  Future<void> _loadMap() async {
    try {
      final position = await _readPosition();
      final compatible = BloodTypes.canReceiveFrom(
        bloodType: widget.selectedBloodType,
      );
      List<DonorPoint> toPoints(Iterable<Donor> donors) => [
        for (final d in donors)
          if (compatible.contains(d.bloodType) &&
              (double.tryParse(d.lat) ?? 0) != 0 &&
              (double.tryParse(d.lon) ?? 0) != 0)
            DonorPoint(
              id: d.id,
              lat: double.parse(d.lat),
              lon: double.parse(d.lon),
              name: d.name,
              bloodType: d.bloodType,
              phone: d.phone,
              secondaryPhone: d.secondaryPhone,
              hasPhone: d.phone.isNotEmpty,
            ),
      ];
      int countOf(List<Donor> list) =>
          list.where((d) => compatible.contains(d.bloodType)).length;

      var points = toPoints(widget.donors);
      var total = countOf(widget.donors);
      final stateId = widget.stateId;
      if (stateId != null) {
        final all = await di.gi<SearchRepo>().mapDonors(
          bloodType: widget.selectedBloodType,
          stateId: stateId,
          districtIds: widget.districtIds,
        );
        all.fold((_) {}, (map) {
          // Phones already on the list screen need not be asked for again.
          final known = {for (final d in widget.donors) d.id: d};
          points = [
            for (final p in map.points)
              if (compatible.contains(p.bloodType))
                (known[p.id]?.phone.isNotEmpty ?? false)
                    ? DonorPoint(
                        id: p.id,
                        lat: p.lat,
                        lon: p.lon,
                        name: p.name,
                        bloodType: p.bloodType,
                        phone: known[p.id]!.phone,
                        secondaryPhone: known[p.id]!.secondaryPhone,
                        hasPhone: true,
                      )
                    : p,
          ];
          total = map.total;
        });
      }
      points = [...points, ...toPoints(widget.nearby)];
      total += countOf(widget.nearby);
      final donorsCentre = _donorsCentre(points);
      final centre = position != null
          ? LatLng(position.latitude, position.longitude)
          : donorsCentre ?? _yemen;
      final zoom = position != null
          ? 11.0
          : donorsCentre != null
          ? 9.0
          : 5.5;
      if (!mounted) return;
      setState(() {
        _centre = centre;
        _hasPosition = position != null;
        _zoom = zoom;
        _points = points;
        _totalDonors = total;
        _groups = _groupByPlace(points);
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'تعذّر عرض الخريطة';
        _loading = false;
      });
    }
  }

  /// The user's position, asking for permission first; null when refused or
  /// unavailable.
  Future<Position?> _readPosition() async {
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return null;
      }
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );
    } catch (_) {
      return null;
    }
  }

  /// Middle of the donors that have a position.
  LatLng? _donorsCentre(List<DonorPoint> points) {
    if (points.isEmpty) return null;
    var lat = 0.0, lon = 0.0;
    for (final p in points) {
      lat += p.lat;
      lon += p.lon;
    }
    return LatLng(lat / points.length, lon / points.length);
  }

  static const String _donorColor = '#1565C0';

  MapLibreMapController? _mapController;

  String _styleUrl() {
    if (_styleIndex != 0) return _styles[_styleIndex].$2;
    try {
      final url = context.read<AppConfigBloc>().data.mapStyleUrl;
      if (url.isNotEmpty) return url;
    } catch (_) {}
    return GlobalAppData.defaultMapStyleUrl;
  }

  void _onMapCreated(MapLibreMapController controller) {
    _mapController = controller;
    controller.onCircleTapped.add(_onCircleTapped);
    controller.onSymbolTapped.add(_onSymbolTapped);
  }

  @override
  void dispose() {
    _mapController?.onCircleTapped.remove(_onCircleTapped);
    _mapController?.onSymbolTapped.remove(_onSymbolTapped);
    super.dispose();
  }

  static const _hintSeenKey = 'hint.searchMap.seen';

  /// One-time explanation, shown over the drawn map.
  Future<void> _showHint() async {
    final prefs = di.gi<SharedPreferences>();
    if (prefs.getBool(_hintSeenKey) == true || !mounted) return;
    await prefs.setBool(_hintSeenKey, true);
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('خريطة المتبرعين'),
        content: const Text(
          'تعرض الخريطة المتبرعين المناسبين لفصيلة الدم المختارة في المحافظة، لتعرف أقربهم إليك وتتواصل معهم مباشرة.',
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('فهمت'),
          ),
        ],
      ),
    );
  }

  Future<void> _onStyleLoaded() async {
    unawaited(_showHint());
    final controller = _mapController;
    if (controller == null) return;
    await controller.clearCircles();
    await controller.clearSymbols();
    final options = <CircleOptions>[];
    final data = <Map<String, dynamic>>[];
    final labels = <SymbolOptions>[];
    final labelData = <Map<String, dynamic>>[];
    for (var i = 0; i < _groups.length; i++) {
      final group = _groups[i];
      final at = LatLng(group.first.lat, group.first.lon);
      options.add(_circle(at, _donorColor, many: group.length > 1));
      data.add({'group': i});
      if (group.length > 1) {
        labels.add(
          SymbolOptions(
            geometry: at,
            textField: '${group.length}',
            textSize: 13,
            textColor: '#FFFFFF',
            fontNames: const ['Noto Sans Regular'],
          ),
        );
        labelData.add({'group': i});
      }
    }
    if (options.isNotEmpty) await controller.addCircles(options, data);
    if (labels.isNotEmpty) {
      await controller.setSymbolTextAllowOverlap(true);
      await controller.addSymbols(labels, labelData);
    }
    // Without the user's position, frame every donor that has one.
    if (!_hasPosition && _points.length > 1) {
      final lats = _points.map((p) => p.lat);
      final lons = _points.map((p) => p.lon);
      await controller.animateCamera(
        CameraUpdate.newLatLngBounds(
          LatLngBounds(
            southwest: LatLng(lats.reduce(math.min), lons.reduce(math.min)),
            northeast: LatLng(lats.reduce(math.max), lons.reduce(math.max)),
          ),
          left: 48,
          right: 48,
          top: 48,
          bottom: 120,
        ),
      );
    }
  }

  CircleOptions _circle(LatLng at, String color, {bool many = false}) =>
      CircleOptions(
    geometry: at,
    circleRadius: many ? 15 : 9,
    circleColor: color,
    circleStrokeColor: '#FFFFFF',
    circleStrokeWidth: 2,
  );

  void _onCircleTapped(Circle circle) => _showGroup(circle.data);

  void _onSymbolTapped(Symbol symbol) => _showGroup(symbol.data);

  void _showGroup(Map? data) {
    if (data == null || !mounted) return;
    final group = _groups[data['group'] as int];
    if (group.length == 1) {
      _showDonor(group.first);
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: ColorManager.white,
      constraints: const BoxConstraints(minWidth: double.infinity),
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text('متبرعون في هذا الموقع (${group.length})'),
            ),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: group.length,
                itemBuilder: (_, i) => ListTile(
                  title: Text(group[i].name),
                  trailing: Text(group[i].bloodType.bloodLtr),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _showDonor(group[i]);
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _callDonor(DonorPoint p) async {
    var numbers = [
      if (p.phone.isNotEmpty) p.phone,
      if (p.phone.isNotEmpty && p.secondaryPhone.isNotEmpty) p.secondaryPhone,
    ];
    if (numbers.isEmpty) {
      final res = await di.gi<SearchRepo>().donorPhones(p.id);
      numbers = res.fold((_) => const <String>[], (v) => v);
      if (numbers.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('تعذّر عرض الرقم الآن، حاول لاحقاً'),
            ),
          );
        }
        return;
      }
    }
    var phone = numbers.first;
    if (numbers.length > 1) {
      if (!mounted) return;
      final chosen = await showDialog<String>(
        context: context,
        builder: (ctx) => SimpleDialog(
          title: const Text('اختر الرقم'),
          children: [
            for (final n in numbers)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(ctx, n),
                child: Text(n, textDirection: TextDirection.ltr),
              ),
          ],
        ),
      );
      if (chosen == null) return;
      phone = chosen;
    }
    final uri = Uri(scheme: 'tel', path: phone);
    await _launcher.launch(
      uri.toString(),
      useSafariVC: false,
      useWebView: false,
      enableJavaScript: false,
      enableDomStorage: false,
      universalLinksOnly: true,
      headers: <String, String>{},
    );
  }

  void _showDonor(DonorPoint p) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: ColorManager.white,
      constraints: const BoxConstraints(minWidth: double.infinity),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${p.name} • ${p.bloodType.bloodLtr}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: ColorManager.darkGrey,
                  fontSize: 18,
                ),
              ),
              const SizedBox(height: 16),
              if (!p.hasPhone)
                const Text('هذا المتبرع لا يعرض رقمه')
              else
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(sheetContext);
                    _callDonor(p);
                  },
                  icon: const Icon(Icons.phone),
                  label: Text(p.phone.isEmpty ? 'اتصال' : 'اتصال ${p.phone}'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _goToMe() async {
    final p = await _readPosition();
    final c = _mapController;
    if (p == null || c == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تعذّر تحديد موقعك. فعّل الموقع من إعدادات الهاتف'),
          ),
        );
      }
      return;
    }
    await c.animateCamera(
      CameraUpdate.newLatLngZoom(LatLng(p.latitude, p.longitude), 13),
    );
  }

  Widget _mapButton(IconData icon, String tooltip, VoidCallback onTap) {
    return Material(
      color: Colors.white,
      elevation: 2,
      shape: const CircleBorder(),
      child: IconButton(
        icon: Icon(icon, color: ColorManager.darkGrey),
        tooltip: tooltip,
        onPressed: onTap,
      ),
    );
  }

  String get _counter {
    final onMap = _points.length;
    if (_totalDonors == 0) return 'لا يوجد متبرعون لهذه الفصيلة';
    final shared = _groups.any((g) => g.length > 1)
        ? '\nالرقم داخل الدائرة = متبرعون في الموقع نفسه، اضغط لعرضهم'
        : '';
    if (onMap >= _totalDonors) return '🔵 متبرعون ($onMap)$shared';
    return '🔵 على الخريطة $onMap من $_totalDonors متبرعاً '
        '(الباقون لم يحدّدوا موقعهم)$shared';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('الخريطة'),
        centerTitle: true,
        elevation: 0,
      ),
      backgroundColor: ColorManager.white,
      body: SafeArea(
        child: _loading
            ? const Center(child: LoadingWidget())
            : _error != null
            ? Center(child: Text(_error!))
            : Stack(
                children: [
                  MapLibreMap(
                    styleString: _styleUrl(),
                    onMapCreated: _onMapCreated,
                    onStyleLoadedCallback: _onStyleLoaded,
                    initialCameraPosition: CameraPosition(
                      target: _centre,
                      zoom: _zoom,
                    ),
                    myLocationEnabled: _hasPosition,
                    compassEnabled: true,
                    compassViewPosition: CompassViewPosition.topLeft,
                    attributionButtonPosition:
                        AttributionButtonPosition.topRight,
                  ),
                  PositionedDirectional(
                    end: 12,
                    top: 12,
                    child: Column(
                      children: [
                        _mapButton(
                          Icons.add,
                          'تكبير',
                          () => _mapController?.animateCamera(
                            CameraUpdate.zoomIn(),
                          ),
                        ),
                        const SizedBox(height: 8),
                        _mapButton(
                          Icons.remove,
                          'تصغير',
                          () => _mapController?.animateCamera(
                            CameraUpdate.zoomOut(),
                          ),
                        ),
                        const SizedBox(height: 8),
                        _mapButton(Icons.my_location, 'موقعي', _goToMe),
                        const SizedBox(height: 8),
                        _mapButton(
                          Icons.explore_outlined,
                          'اتجاه الشمال',
                          () => _mapController?.animateCamera(
                            CameraUpdate.bearingTo(0),
                          ),
                        ),
                        const SizedBox(height: 8),
                        PopupMenuButton<int>(
                          tooltip: 'نوع الخريطة',
                          onSelected: (i) => setState(() => _styleIndex = i),
                          itemBuilder: (_) => [
                            for (var i = 0; i < _styles.length; i++)
                              CheckedPopupMenuItem<int>(
                                value: i,
                                checked: i == _styleIndex,
                                child: Text(_styles[i].$1),
                              ),
                          ],
                          child: Material(
                            color: Colors.white,
                            elevation: 2,
                            shape: const CircleBorder(),
                            child: const Padding(
                              padding: EdgeInsets.all(12),
                              child: Icon(
                                Icons.layers_outlined,
                                color: ColorManager.darkGrey,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    left: 12,
                    right: 12,
                    bottom: 12,
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(10),
                        child: Text(
                          _counter,
                          key: const Key('map_counter'),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
