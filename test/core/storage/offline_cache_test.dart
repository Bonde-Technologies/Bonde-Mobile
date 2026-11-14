import 'dart:async';

import 'package:bonde/core/storage/offline_cache.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:mocktail/mocktail.dart';

class _Box extends Mock implements Box<dynamic> {}

void main() {
  test('concurrent callers wait for the same initialization and box', () async {
    final initialized = Completer<void>();
    final opened = Completer<Box<dynamic>>();
    final box = _Box();
    var initializeCalls = 0;
    var openCalls = 0;
    when(() => box.get('key')).thenReturn('value');
    final cache = HiveOfflineCache.forTesting(
      () {
        initializeCalls++;
        return initialized.future;
      },
      () {
        openCalls++;
        return opened.future;
      },
    );
    final first = cache.init();
    final second = cache.read<String>('key');
    expect(initializeCalls, 1);
    expect(openCalls, 0);
    initialized.complete();
    await Future<void>.delayed(Duration.zero);
    expect(openCalls, 1);
    final third = cache.init();
    opened.complete(box);
    await Future.wait([first, third]);
    expect(await second, 'value');
    await cache.init();
    expect(initializeCalls, 1);
    expect(openCalls, 1);
  });

  test('failed Hive initialization can be retried', () async {
    var attempts = 0;
    final box = _Box();
    final cache = HiveOfflineCache.forTesting(() async {
      if (++attempts == 1) throw StateError('initialization failed');
    }, () async => box);
    await expectLater(cache.init(), throwsStateError);
    await cache.init();
    expect(attempts, 2);
  });

  test('failed box opening is shared and a later call can retry', () async {
    final opened = Completer<Box<dynamic>>();
    final box = _Box();
    var opens = 0;
    final cache = HiveOfflineCache.forTesting(
      () async {},
      () => ++opens == 1 ? opened.future : Future.value(box),
    );
    final first = expectLater(cache.init(), throwsStateError);
    final second = expectLater(cache.init(), throwsStateError);
    await Future<void>.delayed(Duration.zero);
    opened.completeError(StateError('opening failed'));
    await Future.wait([first, second]);
    expect(opens, 1);
    await cache.init();
    expect(opens, 2);
  });
}
