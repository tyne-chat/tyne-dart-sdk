import 'dart:async';

import 'package:dio/dio.dart';
import 'package:fluxer_dart/gateway_client/gateway_connection.dart';
import 'package:fluxer_dart/gateway_client/gateway_models.dart';
import 'package:test/test.dart';

import 'fake_gateway_socket.dart';

/// A socket whose handshake ends when the test says so.
class _SlowSocket extends FakeGatewaySocket {
  final Completer<void> handshake = Completer<void>();

  @override
  Future<void> get ready => handshake.future;
}

// Fork: a connection that is suspended while its WebSocket handshake is still
// pending, and is wanted again before that handshake ends, opens a new socket.
// It used to wait for the abandoned attempt and stay disconnected
// (tyne-chat/tyne#1336).
void main() {
  for (final bool succeeds in <bool>[true, false]) {
    test('wanted again after a suspend during the handshake, it connects '
        '(the old handshake ${succeeds ? 'succeeds' : 'fails'})', () async {
      final List<_SlowSocket> sockets = <_SlowSocket>[];
      final GatewayConnection gateway = GatewayConnection(
        token: 'token',
        dio: Dio(),
        gatewayUrl: 'wss://gateway.test',
        compress: 'none',
        openSocket: (Uri uri, {Map<String, String>? headers}) {
          final _SlowSocket socket = _SlowSocket();
          sockets.add(socket);
          return socket;
        },
      );
      addTearDown(gateway.dispose);

      unawaited(gateway.connect());
      await waitFor(() => sockets.length == 1);
      await gateway.suspend();
      expect(gateway.state, GatewayState.disconnected);

      final Future<void> wanted = gateway.unsuspendAndReconnect();
      await waitFor(() => sockets.length == 2);

      // The end of the abandoned handshake changes nothing.
      if (succeeds) {
        sockets.first.handshake.complete();
      } else {
        sockets.first.handshake.completeError(StateError('closed'));
      }
      await pump();
      expect(gateway.state, GatewayState.connecting);

      sockets.last.handshake.complete();
      await wanted;
      expect(sockets, hasLength(2));
      expect(gateway.state, isNot(GatewayState.disconnected));
    });
  }
}
