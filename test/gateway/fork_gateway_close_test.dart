import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:fluxer_dart/gateway_client/gateway_connection.dart';
import 'package:fluxer_dart/gateway_client/gateway_models.dart';
import 'package:test/test.dart';

// Fork: closing the gateway while its WebSocket handshake is still pending
// must not wait on that handshake. Sign-out awaits disconnect(), and an
// account switch disposes the connection (tyne-chat/tyne#1017). Kept apart from
// upstream's connection tests so they stay as upstream has them.
void main() {
  late ServerSocket server;
  final List<Socket> held = <Socket>[];
  late Completer<void> handshakeStarted;

  setUp(() async {
    held.clear();
    handshakeStarted = Completer<void>();
    // Accepts the TCP connection and never answers the WebSocket upgrade.
    server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((Socket socket) {
      held.add(socket);
      if (!handshakeStarted.isCompleted) {
        handshakeStarted.complete();
      }
    });
  });

  tearDown(() async {
    for (final Socket socket in held) {
      socket.destroy();
    }
    await server.close();
  });

  GatewayConnection connection() => GatewayConnection(
    token: 'token',
    dio: Dio(),
    gatewayUrl: 'ws://127.0.0.1:${server.port}',
  );

  test('disconnect during a pending handshake returns promptly', () async {
    final GatewayConnection gateway = connection();
    unawaited(gateway.connect());
    await handshakeStarted.future;

    final Stopwatch elapsed = Stopwatch()..start();
    await gateway.disconnect().timeout(const Duration(seconds: 10));
    expect(elapsed.elapsed, lessThan(const Duration(seconds: 5)));
    expect(gateway.state, GatewayState.disconnected);

    await gateway.dispose();
  });

  test('dispose during a pending handshake returns promptly', () async {
    final GatewayConnection gateway = connection();
    unawaited(gateway.connect());
    await handshakeStarted.future;

    final Stopwatch elapsed = Stopwatch()..start();
    await gateway.dispose().timeout(const Duration(seconds: 10));
    expect(elapsed.elapsed, lessThan(const Duration(seconds: 5)));
  });
}
