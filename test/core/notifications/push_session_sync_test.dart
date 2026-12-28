import 'dart:async';

import 'package:bonde/core/notifications/push_service.dart';
import 'package:bonde/core/notifications/push_session_sync.dart';
import 'package:bonde/core/services/logging_service.dart';
import 'package:bonde/features/notifications/data/notifications_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _Push extends Mock implements PushService {}

class _Repository extends Mock implements NotificationsRepository {}

class _Log extends Mock implements LoggingService {}

void main() {
  late _Push push;
  late _Repository repository;
  late StreamController<String> tokens;
  late PushSessionSync sync;
  setUp(() {
    push = _Push();
    repository = _Repository();
    tokens = StreamController.broadcast();
    when(push.initialize).thenAnswer((_) async {});
    when(push.checkPermission).thenAnswer((_) async => true);
    when(push.getToken).thenAnswer((_) async => 'original-token');
    when(() => push.onTokenRefresh).thenAnswer((_) => tokens.stream);
    when(() => repository.registerDevice(any())).thenAnswer((_) async {});
    when(() => repository.unregisterDevice(any())).thenAnswer((_) async {});
    sync = PushSessionSync(push, repository, _Log());
  });
  tearDown(() async {
    await sync.stop();
    await tokens.close();
  });

  test('stopping during initialization prevents late registration', () async {
    final ready = Completer<void>();
    when(push.initialize).thenAnswer((_) => ready.future);
    final starting = sync.start();
    await pumpEventQueue();
    await sync.stop();
    ready.complete();
    await starting;
    verifyNever(() => repository.registerDevice(any()));
  });
  test('stopping during registration unregisters that exact token', () async {
    final registered = Completer<void>();
    when(
      () => repository.registerDevice(any()),
    ).thenAnswer((_) => registered.future);
    final starting = sync.start();
    await pumpEventQueue();
    final stopping = sync.stop();
    registered.complete();
    await Future.wait([starting, stopping]);
    verify(() => repository.unregisterDevice('original-token')).called(1);
  });
  test(
    'rotation removes the superseded token and stop removes the new one',
    () async {
      await sync.start();
      tokens.add('rotated-token');
      await pumpEventQueue();
      await sync.stop();
      verify(() => repository.unregisterDevice('original-token')).called(1);
      verify(() => repository.unregisterDevice('rotated-token')).called(1);
    },
  );
  test('missing token leaves registration retryable', () async {
    when(push.getToken).thenAnswer((_) async => null);
    await sync.start();
    expect(sync.registered, isFalse);
    when(push.getToken).thenAnswer((_) async => 'retry-token');
    await sync.start();
    expect(sync.registered, isTrue);
    verify(() => repository.registerDevice('retry-token')).called(1);
  });
  test('failed registration leaves explicit enable retryable', () async {
    when(
      () => repository.registerDevice(any()),
    ).thenThrow(StateError('offline'));
    await sync.start();
    expect(sync.registered, isFalse);
    when(() => repository.registerDevice(any())).thenAnswer((_) async {});
    await sync.start();
    expect(sync.registered, isTrue);
  });
  test('failed unregister is reported separately from local stop', () async {
    await sync.start();
    when(
      () => repository.unregisterDevice(any()),
    ).thenThrow(StateError('offline'));
    await sync.stop();
    expect(sync.registered, isFalse);
    expect(sync.removalUnconfirmed, isTrue);
  });
  test('permission denial never registers a push token', () async {
    when(push.checkPermission).thenAnswer((_) async => false);
    await sync.start();
    verifyNever(push.requestPermission);
    verifyNever(() => repository.registerDevice(any()));
  });
}
