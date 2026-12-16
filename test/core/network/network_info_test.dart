import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nabdh_alyaman/core/network/network_info.dart';

void main() {
  test('connected when the API host resolves', () async {
    final info = NetworkInfoChecker(
      lookup: (_) async => [InternetAddress.loopbackIPv4],
    );
    expect(await info.isConnected, isTrue);
  });

  test('offline when the host cannot be resolved', () async {
    final info = NetworkInfoChecker(
      lookup: (_) async => throw const SocketException('no network'),
    );
    expect(await info.isConnected, isFalse);
  });

  test('slow DNS does not block the request', () async {
    final info = NetworkInfoChecker(
      lookup: (_) => Completer<List<InternetAddress>>().future,
      timeout: const Duration(milliseconds: 10),
    );
    expect(await info.isConnected, isTrue);
  });
}
