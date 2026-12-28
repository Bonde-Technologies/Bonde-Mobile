import 'dart:async';
import 'package:bonde/core/constants/storage_keys.dart';
import 'package:bonde/core/storage/token_storage.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class Storage extends Mock implements FlutterSecureStorage {}

void main() {
  setUpAll(() => registerFallbackValue(const AndroidOptions()));
  for (final first in ['delete', 'save']) {
    test('$first finishes before the next mutation or read', () async {
      final platform = Storage(), gate = Completer<void>();
      final values = <String, String>{StorageKeys.accessToken: 'old'};
      var writes = 0, deletes = 0;
      when(
        () => platform.write(
          key: any(named: 'key'),
          value: any(named: 'value'),
          aOptions: any(named: 'aOptions'),
        ),
      ).thenAnswer((i) async {
        writes++;
        if (first == 'save') await gate.future;
        values[i.namedArguments[#key] as String] =
            i.namedArguments[#value] as String;
      });
      when(
        () => platform.delete(
          key: any(named: 'key'),
          aOptions: any(named: 'aOptions'),
        ),
      ).thenAnswer((i) async {
        deletes++;
        if (first == 'delete') await gate.future;
        values.remove(i.namedArguments[#key]);
      });
      when(
        () => platform.read(
          key: any(named: 'key'),
          aOptions: any(named: 'aOptions'),
        ),
      ).thenAnswer((i) async => values[i.namedArguments[#key]]);
      final tokens = SecureTokenStorage(platform);
      final initial = first == 'delete'
          ? tokens.clearAll()
          : tokens.saveTokens(
              accessToken: 'new',
              refreshToken: 'refresh',
              expiry: DateTime(2030),
            );
      final next = first == 'delete'
          ? tokens.saveTokens(
              accessToken: 'new',
              refreshToken: 'refresh',
              expiry: DateTime(2030),
            )
          : tokens.clearAll();
      var readFinished = false;
      final read = tokens.readAccessToken().then((value) {
        readFinished = true;
        return value;
      });
      await Future<void>.delayed(Duration.zero);
      if (first == 'delete') {
        expect(writes, 0);
      } else {
        expect(deletes, 0);
      }
      expect(readFinished, false);
      gate.complete();
      await initial;
      await next;
      expect(await read, first == 'delete' ? 'new' : null);
    });
  }
  test('failed save does not block later session cleanup', () async {
    final platform = Storage();
    when(
      () => platform.write(
        key: any(named: 'key'),
        value: any(named: 'value'),
        aOptions: any(named: 'aOptions'),
      ),
    ).thenThrow(StateError('fixture write failure'));
    when(
      () => platform.delete(
        key: any(named: 'key'),
        aOptions: any(named: 'aOptions'),
      ),
    ).thenAnswer((_) async {});
    final tokens = SecureTokenStorage(platform);
    await expectLater(
      tokens.saveTokens(
        accessToken: 'fixture',
        refreshToken: 'fixture',
        expiry: DateTime(2030),
      ),
      throwsStateError,
    );
    await tokens.clearAll();
    verify(
      () => platform.delete(
        key: StorageKeys.accessToken,
        aOptions: any(named: 'aOptions'),
      ),
    ).called(1);
  });
}
