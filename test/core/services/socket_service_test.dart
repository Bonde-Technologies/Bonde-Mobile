import 'dart:async';

import 'package:bonde/core/services/socket_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

class _Channel extends Mock implements WebSocketChannel {}

class _Sink extends Mock implements WebSocketSink {}

class _Connection {
  final channel = _Channel();
  final sink = _Sink();
  final events = StreamController<dynamic>();
  final ready = Completer<void>();

  _Connection() {
    when(() => channel.stream).thenAnswer((_) => events.stream);
    when(() => channel.sink).thenReturn(sink);
    when(() => channel.ready).thenAnswer((_) => ready.future);
    when(() => sink.close()).thenAnswer((_) async {});
  }

  Future<void> dispose() async {
    await sink.close();
    await events.close();
  }
}

Future<void> tick() => Future<void>.delayed(Duration.zero);

void main() {
  test(
    'only reports connected after handshake and rejects early sends',
    () async {
      final connection = _Connection();
      final service = WebSocketService.forTesting((_) => connection.channel);
      final connecting = service.connect('wss://example.test');
      await tick();
      expect(service.isConnected, isFalse);
      await expectLater(service.send({'test': true}), throwsStateError);
      connection.ready.complete();
      await connecting;
      expect(service.isConnected, isTrue);
      await service.send({'test': true});
      verify(() => connection.sink.add('{"test":true}')).called(1);
      await service.disconnect();
      expect(service.isConnected, isFalse);
      await connection.events.close();
    },
  );

  for (final error in [false, true]) {
    test(
      'remote ${error ? 'error' : 'close'} clears connection and closes messages',
      () async {
        final connection = _Connection();
        final service = WebSocketService.forTesting((_) => connection.channel);
        connection.ready.complete();
        await service.connect('wss://example.test');
        final messages = service.messages.toList();
        if (error) {
          connection.events.addError(StateError('connection lost'));
        } else {
          await connection.events.close();
        }
        await messages;
        expect(service.isConnected, isFalse);
        await expectLater(service.send({}), throwsStateError);
        await service.disconnect();
        if (error) await connection.events.close();
      },
    );
  }

  test(
    'failed handshake clears state and a new connection can succeed',
    () async {
      final first = _Connection();
      final second = _Connection();
      var calls = 0;
      final service = WebSocketService.forTesting(
        (_) => ++calls == 1 ? first.channel : second.channel,
      );
      final failure = expectLater(
        service.connect('wss://example.test'),
        throwsStateError,
      );
      await tick();
      first.ready.completeError(StateError('handshake failed'));
      await failure;
      expect(service.isConnected, isFalse);
      second.ready.complete();
      await service.connect('wss://example.test');
      expect(service.isConnected, isTrue);
      await service.disconnect();
      await first.dispose();
      await second.dispose();
    },
  );

  test('late handshake cannot reconnect after disconnect', () async {
    final connection = _Connection();
    final service = WebSocketService.forTesting((_) => connection.channel);
    final connecting = service.connect('wss://example.test');
    await tick();
    await service.disconnect();
    connection.ready.complete();
    await connecting;
    expect(service.isConnected, isFalse);
    await connection.events.close();
  });

  test('old handshake cannot change a replacement connection', () async {
    final first = _Connection();
    final second = _Connection();
    var calls = 0;
    final service = WebSocketService.forTesting(
      (_) => ++calls == 1 ? first.channel : second.channel,
    );
    final connecting = service.connect('wss://first.test');
    await tick();
    second.ready.complete();
    await service.connect('wss://second.test');
    first.ready.complete();
    await connecting;
    expect(service.isConnected, isTrue);
    await service.send({'new': true});
    verify(() => second.sink.add('{"new":true}')).called(1);
    verifyNever(() => first.sink.add(any<dynamic>()));
    await service.disconnect();
    await first.dispose();
    await second.dispose();
  });
}
