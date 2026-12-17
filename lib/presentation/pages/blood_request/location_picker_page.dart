import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:geolocator/geolocator.dart';
import 'package:maplibre_gl/maplibre_gl.dart';

import '../../resources/color_manageer.dart';
import '../../widgets/forms/my_button.dart';
import '../../widgets/maps/map_style.dart';

/// Pick a place by moving the map under a fixed pin. Returns the [LatLng] of
/// the pin, or null when the user goes back.
class LocationPickerPage extends StatefulWidget {
  const LocationPickerPage({super.key, required this.start, this.zoom = 13});

  final LatLng start;
  final double zoom;

  @override
  State<LocationPickerPage> createState() => _LocationPickerPageState();
}

class _LocationPickerPageState extends State<LocationPickerPage> {
  MapLibreMapController? _controller;
  bool _locating = false;

  Future<void> _useMyLocation() async {
    setState(() => _locating = true);
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        Fluttertoast.showToast(msg: 'يُرجى السماح بالوصول إلى الموقع');
        return;
      }
      final p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 12),
        ),
      );
      await _controller?.animateCamera(
        CameraUpdate.newLatLngZoom(LatLng(p.latitude, p.longitude), 15),
      );
    } catch (_) {
      Fluttertoast.showToast(msg: 'تعذّر تحديد الموقع');
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  void _confirm() {
    final target = _controller?.cameraPosition?.target ?? widget.start;
    Navigator.pop(context, target);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('حدّد الموقع على الخريطة')),
      body: Stack(
        children: [
          MapLibreMap(
            styleString: mapStyleUrl(context),
            initialCameraPosition: CameraPosition(
              target: widget.start,
              zoom: widget.zoom,
            ),
            trackCameraPosition: true,
            compassEnabled: false,
            onMapCreated: (c) => _controller = c,
            attributionButtonPosition: AttributionButtonPosition.topRight,
          ),
          // Fixed in the middle: its tip marks the chosen place.
          IgnorePointer(
            child: Center(
              child: Transform.translate(
                offset: const Offset(0, -24),
                child: const Icon(
                  Icons.location_on,
                  size: 48,
                  color: ColorManager.primary,
                ),
              ),
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 16,
            child: SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  MyButton(
                    title: 'موقعي',
                    variant: MyButtonVariant.secondary,
                    icon: Icons.my_location,
                    onPressed: _locating ? () {} : _useMyLocation,
                  ),
                  const SizedBox(height: 8),
                  MyButton(title: 'تأكيد الموقع', onPressed: _confirm),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
