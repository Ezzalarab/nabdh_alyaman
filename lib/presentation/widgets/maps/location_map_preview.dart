import 'package:flutter/material.dart';
import 'package:maplibre_gl/maplibre_gl.dart';

import '../../resources/color_manageer.dart';
import 'map_style.dart';

/// A small map that cannot be moved, with a pin at [at].
class LocationMapPreview extends StatelessWidget {
  const LocationMapPreview({super.key, required this.at, this.height = 150});

  final LatLng at;
  final double height;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        height: height,
        child: Stack(
          alignment: Alignment.center,
          children: [
            IgnorePointer(
              child: MapLibreMap(
                // A new position builds a new map: the preview never pans.
                key: ValueKey('${at.latitude},${at.longitude}'),
                styleString: mapStyleUrl(context),
                initialCameraPosition: CameraPosition(target: at, zoom: 13),
                compassEnabled: false,
                attributionButtonPosition: AttributionButtonPosition.bottomLeft,
                rotateGesturesEnabled: false,
                tiltGesturesEnabled: false,
                scrollGesturesEnabled: false,
                zoomGesturesEnabled: false,
              ),
            ),
            // The pin's tip sits on the centre of the map.
            Transform.translate(
              offset: const Offset(0, -16),
              child: const Icon(
                Icons.location_on,
                size: 36,
                color: ColorManager.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
