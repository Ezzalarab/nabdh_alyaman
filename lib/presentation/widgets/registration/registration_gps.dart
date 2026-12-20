import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:geolocator/geolocator.dart';

import '../forms/my_button.dart';

/// The optional device position of a registration.
class RegistrationGps {
  double? lat;
  double? lon;

  /// Asks for the location only when it was never granted: a user who already
  /// allowed it is not asked again, we just read it.
  Future<void> maybeAsk(BuildContext context) async {
    try {
      final permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.whileInUse ||
          permission == LocationPermission.always) {
        await _read();
        return;
      }
      if (permission == LocationPermission.deniedForever) return;
    } catch (_) {
      return;
    }
    if (!context.mounted) return;
    await _dialog(context);
  }

  Future<void> _dialog(BuildContext context) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        content: const Text(
          'يُستحسن السماح بالوصول إلى موقعك التقريبي ليتمكّن المحتاجون القريبون من الوصول إليك.',
          textAlign: TextAlign.center,
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actionsAlignment: MainAxisAlignment.spaceEvenly,
        actions: [
          MyButton(
            title: 'سماح',
            minWidth: 100,
            onPressed: () async {
              Navigator.of(dialogContext).pop();
              try {
                await _read();
              } catch (_) {
                Fluttertoast.showToast(
                  msg: 'تعذّر تحديد موقعك، يمكنك المتابعة بدونه',
                );
              }
            },
          ),
          MyButton(
            title: 'رفض',
            variant: MyButtonVariant.secondary,
            minWidth: 100,
            onPressed: () => Navigator.pop(dialogContext),
          ),
        ],
      ),
    );
  }

  Future<void> _read() async {
    if (!await Geolocator.isLocationServiceEnabled()) return;
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return;
    }
    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
    );
    lat = position.latitude;
    lon = position.longitude;
  }
}
