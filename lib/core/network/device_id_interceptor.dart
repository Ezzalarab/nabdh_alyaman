import 'package:dio/dio.dart';

import '../../data/datasources/local/preferences_local_datasource.dart';

/// Attaches stable [x-device-id] (see `PreferencesLocalDataSource`).
///
/// If the id cannot be read, the request still goes out without it.
class DeviceIdInterceptor extends Interceptor {
  DeviceIdInterceptor(this._prefs);

  final PreferencesLocalDataSource _prefs;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    try {
      options.headers['x-device-id'] = await _prefs.getOrCreateDeviceId();
    } catch (_) {
      // Proceed without the header.
    }
    handler.next(options);
  }
}
