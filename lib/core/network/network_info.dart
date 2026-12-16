import 'dart:async';
import 'dart:io';

import '../config/app_config.dart';

abstract class NetworkInfo {
  Future<bool> get isConnected;
}

/// Resolves our own API host only. Probing third-party sites is wrong here:
/// any of them being blocked or slow made a working connection look offline.
/// Real transport errors are reported by the request itself.
class NetworkInfoChecker implements NetworkInfo {
  NetworkInfoChecker({
    Future<List<InternetAddress>> Function(String host)? lookup,
    this.timeout = const Duration(seconds: 8),
  }) : _lookup = lookup ?? InternetAddress.lookup;

  final Future<List<InternetAddress>> Function(String host) _lookup;
  final Duration timeout;

  @override
  Future<bool> get isConnected async {
    try {
      final host = Uri.parse(AppConfig.apiBaseUrl).host;
      final result = await _lookup(host).timeout(timeout);
      return result.isNotEmpty;
    } on SocketException {
      return false;
    } on TimeoutException {
      // Slow DNS is not proof of being offline: let the request try.
      return true;
    }
  }
}
