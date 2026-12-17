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
import '../blocs/app_config/app_config_bloc.dart';
import '../resources/color_manageer.dart';
import '../widgets/common/loading_widget.dart';

class SearchMapPage extends StatelessWidget {
  const SearchMapPage({
    super.key,
    required this.donors,
    required this.nearby,
    required this.selectedBloodType,
  });

  /// The same lists the results screen shows: the map draws exactly these.
  final List<Donor> donors;
  final List<Donor> nearby;
  final String selectedBloodType;

  static const String routeName = 'search_map';

  @override
  Widget build(BuildContext context) {
    return _SearchMapView(
      donors: donors,
      nearby: nearby,
      selectedBloodType: selectedBloodType,
    );
  }
}

class _SearchMapView extends StatefulWidget {
  const _SearchMapView({
    required this.donors,
    required this.nearby,
    required this.selectedBloodType,
  });

  final List<Donor> donors;
  final List<Donor> nearby;
  final String selectedBloodType;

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
      final all = [
        ...widget.donors,
        ...widget.nearby,
      ].where((d) => compatible.contains(d.bloodType)).toList(growable: false);
      final points = <DonorPoint>[];
      for (final donor in all) {
        final lat = double.tryParse(donor.lat);
        final lon = double.tryParse(donor.lon);
        if (lat == null || lon == null || lat == 0 || lon == 0) continue;
        points.add(
          DonorPoint(
            lat: lat,
            lon: lon,
            name: donor.name,
            phone: donor.phone,
            bloodType: donor.bloodType,
            token: donor.token,
          ),
        );
      }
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
        _totalDonors = all.length;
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
  }

  @override
  void dispose() {
    _mapController?.onCircleTapped.remove(_onCircleTapped);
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
    final options = <CircleOptions>[];
    final data = <Map<String, dynamic>>[];
    for (var i = 0; i < _points.length; i++) {
      final p = _points[i];
      options.add(_circle(LatLng(p.lat, p.lon), _donorColor));
      data.add({'kind': 'donor', 'index': i});
    }
    if (options.isNotEmpty) await controller.addCircles(options, data);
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

  CircleOptions _circle(LatLng at, String color) => CircleOptions(
    geometry: at,
    circleRadius: 9,
    circleColor: color,
    circleStrokeColor: '#FFFFFF',
    circleStrokeWidth: 2,
  );

  void _onCircleTapped(Circle circle) {
    final data = circle.data;
    if (data == null || !mounted) return;
    _showDonor(_points[data['index'] as int]);
  }

  Future<void> _callDonor(DonorPoint p) async {
    final uri = Uri(scheme: 'tel', path: p.phone);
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
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(sheetContext);
                    _callDonor(p);
                  },
                  icon: const Icon(Icons.phone),
                  label: Text('اتصال ${p.phone}'),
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
    if (onMap == _totalDonors) return '🔵 متبرعون ($onMap)';
    return '🔵 على الخريطة $onMap من $_totalDonors متبرعاً '
        '(الباقون لم يحدّدوا موقعهم)';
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
