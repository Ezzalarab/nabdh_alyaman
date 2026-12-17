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
import '../../domain/entities/blood_request.dart';
import '../../domain/entities/blood_types.dart';
import '../../domain/entities/donor.dart';
import '../../domain/entities/donor_point.dart';
import '../../domain/entities/global_app_data.dart';
import '../blocs/app_config/app_config_bloc.dart';
import '../blocs/blood_request/blood_request_bloc.dart';
import '../blocs/blood_request/blood_request_scope.dart';
import '../resources/color_manageer.dart';
import '../widgets/common/loading_widget.dart';
import 'blood_request/blood_request_detail_page.dart';

class SearchMapPage extends StatelessWidget {
  const SearchMapPage({
    super.key,
    required this.stateDonors,
    required this.selectedBloodType,
    this.stateId,
  });

  final List<Donor> stateDonors;
  final String selectedBloodType;
  final int? stateId;

  static const String routeName = 'search_map';

  @override
  Widget build(BuildContext context) {
    return BloodRequestScope(
      child: _SearchMapView(
        stateDonors: stateDonors,
        selectedBloodType: selectedBloodType,
        stateId: stateId,
      ),
    );
  }
}

class _SearchMapView extends StatefulWidget {
  const _SearchMapView({
    required this.stateDonors,
    required this.selectedBloodType,
    this.stateId,
  });

  final List<Donor> stateDonors;
  final String selectedBloodType;
  final int? stateId;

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
  List<DonorPoint> _nearbyDonors = [];
  List<BloodRequest> _nearbyRequests = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadMap();
  }

  Future<void> _loadMap() async {
    final bloodRequestBloc = context.read<BloodRequestBloc>();
    try {
      final position = await _readPosition();
      final donorsCentre = _donorsCentre();
      final centre = position != null
          ? LatLng(position.latitude, position.longitude)
          : donorsCentre ?? _yemen;
      final zoom = position != null
          ? 12.0
          : donorsCentre != null
          ? 9.0
          : 5.5;
      final me = DonorPoint(
        lat: centre.latitude,
        lon: centre.longitude,
        name: 'أنا',
        bloodType: '',
        phone: '',
        token: '',
      );
      final compatible = BloodTypes.canReceiveFrom(
        bloodType: widget.selectedBloodType,
      );
      final points = <DonorPoint>[];
      for (final donor in widget.stateDonors) {
        if (!compatible.contains(donor.bloodType)) continue;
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
      // Without the user's position "nearby" means nothing: show the whole
      // governorate.
      final nearbyDonors = position == null
          ? points
          : _filterDonorPoints(base: me, points: points, distanceKm: 20);

      List<BloodRequest> nearbyRequests = [];
      bloodRequestBloc.add(
        BloodRequestListLoadRequested(
          bloodType: widget.selectedBloodType,
          stateId: widget.stateId,
          limit: 50,
        ),
      );
      await bloodRequestBloc.stream.firstWhere(
        (s) => s is BloodRequestListLoaded || s is BloodRequestFailure,
      );
      final listState = bloodRequestBloc.state;
      if (listState is BloodRequestListLoaded) {
        nearbyRequests = listState.items
            .where((r) => r.isOpen && r.lat != 0 && r.lon != 0)
            .where(
              (r) =>
                  position == null ||
                  _distanceKm(me.lat, me.lon, r.lat, r.lon) < 20,
            )
            .toList(growable: false);
      }

      if (!mounted) return;
      setState(() {
        _centre = centre;
        _hasPosition = position != null;
        _zoom = zoom;
        _nearbyDonors = nearbyDonors;
        _nearbyRequests = nearbyRequests;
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

  /// Middle of the chosen governorate, taken from its donors' positions.
  LatLng? _donorsCentre() {
    var lat = 0.0, lon = 0.0, count = 0;
    for (final donor in widget.stateDonors) {
      final a = double.tryParse(donor.lat);
      final o = double.tryParse(donor.lon);
      if (a == null || o == null || a == 0 || o == 0) continue;
      lat += a;
      lon += o;
      count++;
    }
    return count == 0 ? null : LatLng(lat / count, lon / count);
  }

  List<DonorPoint> _filterDonorPoints({
    required DonorPoint base,
    required List<DonorPoint> points,
    required double distanceKm,
  }) {
    return points
        .where(
          (p) => _distanceKm(base.lat, base.lon, p.lat, p.lon) < distanceKm,
        )
        .toList(growable: false);
  }

  double _distanceKm(double lat1, double lon1, double lat2, double lon2) {
    const r = 6371.0;
    final dLat = _deg2rad(lat2 - lat1);
    final dLon = _deg2rad(lon2 - lon1);
    final x =
        math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_deg2rad(lat1)) *
            math.cos(_deg2rad(lat2)) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    final c = 2 * math.atan2(math.sqrt(x), math.sqrt(1 - x));
    return r * c;
  }

  double _deg2rad(double deg) => deg * (math.pi / 180);

  static const String _donorColor = '#1565C0';
  static const String _requestColor = '#E53935';

  MapLibreMapController? _mapController;

  String _styleUrl() {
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
    for (var i = 0; i < _nearbyDonors.length; i++) {
      final p = _nearbyDonors[i];
      options.add(_circle(LatLng(p.lat, p.lon), _donorColor));
      data.add({'kind': 'donor', 'index': i});
    }
    for (var i = 0; i < _nearbyRequests.length; i++) {
      final r = _nearbyRequests[i];
      options.add(_circle(LatLng(r.lat, r.lon), _requestColor));
      data.add({'kind': 'request', 'index': i});
    }
    if (options.isNotEmpty) await controller.addCircles(options, data);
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
    final index = data['index'] as int;
    if (data['kind'] == 'donor') {
      _showDonor(_nearbyDonors[index]);
    } else {
      _openRequest(_nearbyRequests[index]);
    }
  }

  void _openRequest(BloodRequest r) {
    Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (_) => BloodRequestDetailPage(requestId: r.id),
      ),
    );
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
                    attributionButtonPosition:
                        AttributionButtonPosition.topRight,
                  ),
                  Positioned(
                    left: 12,
                    right: 12,
                    bottom: 12,
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(10),
                        child: Text(
                          '🔵 متبرعون (${_nearbyDonors.length})  •  🔴 طلبات استغاثة (${_nearbyRequests.length})',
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
