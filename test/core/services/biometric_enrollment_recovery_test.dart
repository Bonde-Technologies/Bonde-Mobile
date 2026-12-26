import 'dart:async';

import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/services/biometric_enrollment_recovery.dart';
import 'package:bonde/core/services/biometric_service.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/biometric_enrollment_fakes.dart';

class RecoveryService implements BiometricService {
  bool enabled = false, failWrite = false;
  int writes = 0;
  Future<void> Function(bool)? beforeWrite;
  @override
  Future<bool> isBiometricEnabled() async => enabled;
  @override
  Future<void> setBiometricEnabled(bool value) async {
    writes++;
    await beforeWrite?.call(value);
    if (failWrite) throw StateError('Local write failed');
    enabled = value;
  }

  @override
  Future<bool> isBiometricAvailable() async => true;
  @override
  Future<bool> authenticate({required String reason}) async => true;
}

class RecoveryApi extends Mock implements ApiClient {
  final payloads = <Map<String, dynamic>>[];
  CancelToken? token;
  bool fail = false;
  Future<void> Function()? gate;
  @override
  Future<Response<T>> post<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
    bool showProcessing = true,
  }) async {
    expect(path, '/biometric-devices/local');
    payloads.add(Map<String, dynamic>.from(data! as Map));
    token = cancelToken;
    await gate?.call();
    if (fail) throw StateError('Offline');
    return Response<T>(
      requestOptions: RequestOptions(path: path),
      statusCode: 200,
    );
  }
}

class AckFailStore extends MemoryEnrollmentStore {
  @override
  Future<void> write(String raw) async {
    if (BiometricEnrollmentPending.parse(raw).reported) {
      throw StateError('Ack save failed');
    }
    await super.write(raw);
  }
}

void main() {
  const yes = BiometricOutcome.success();
  late RecoveryService service;
  late RecoveryApi api;
  late MemoryEnrollmentStore store;
  late BiometricEnrollmentRecovery recovery;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    service = RecoveryService();
    api = RecoveryApi();
    store = MemoryEnrollmentStore();
    recovery = testEnrollment(service, api, store: store);
  });
  test(
    'canceled/unrecognized outcomes cannot start a durable transaction',
    () async {
      for (final issue in [
        BiometricIssue.canceled,
        BiometricIssue.notRecognized,
      ]) {
        await expectLater(
          recovery.enable(BiometricOutcome.failure(issue)),
          throwsA(isA<BiometricEnrollmentException>()),
        );
      }
      expect(store.value, isNull);
      expect(api.payloads, isEmpty);
      expect(service.writes, 0);
    },
  );
  test('journal write failure precedes any remote or local enable', () async {
    store.failWrite = true;
    await expectLater(recovery.enable(yes), throwsStateError);
    expect(api.payloads, isEmpty);
    expect(service.writes, 0);
  });
  for (final prior in [false, true]) {
    test(
      'report rejection/offline preserves prior enabled=$prior and durable intent',
      () async {
        service.enabled = prior;
        api.fail = true;
        await expectLater(recovery.enable(yes), throwsStateError);
        expect(service.enabled, prior);
        expect(service.writes, 0);
        expect((await recovery.pending())!.reported, isFalse);
        expect(api.payloads.single['biometricType'], 'DEVICE');
        api.fail = false;
        await recovery.enable(yes);
        expect(api.payloads[0]['deviceId'], api.payloads[1]['deviceId']);
        expect(service.enabled, isTrue);
        expect(store.value, isNull);
      },
    );
  }
  test(
    'report acknowledged + local failure survives restart; fresh verification retries only local write',
    () async {
      service.failWrite = true;
      await expectLater(recovery.enable(yes), throwsStateError);
      expect((await recovery.pending())!.reported, isTrue);
      expect(service.enabled, isFalse);
      final restarted = testEnrollment(service, api, store: store);
      expect(await restarted.pending(), isNotNull);
      expect(service.writes, 1);
      await expectLater(
        restarted.enable(
          const BiometricOutcome.failure(BiometricIssue.canceled),
        ),
        throwsA(isA<BiometricEnrollmentException>()),
      );
      expect(api.payloads, hasLength(1));
      expect(service.enabled, isFalse);
      service.failWrite = false;
      await restarted.enable(yes);
      expect(api.payloads, hasLength(1));
      expect(service.enabled, isTrue);
      expect(store.value, isNull);
    },
  );
  test(
    'lost durable report acknowledgement repeats the same scoped upsert',
    () async {
      final failing = AckFailStore();
      final r = testEnrollment(service, api, store: failing);
      await expectLater(r.enable(yes), throwsStateError);
      expect(service.enabled, isFalse);
      store.value = failing.value;
      await recovery.enable(yes);
      expect(api.payloads[0], api.payloads[1]);
      expect(service.enabled, isTrue);
    },
  );
  test(
    'cleanup failure preserves enabled preference; retry does not report twice',
    () async {
      store.failClear = true;
      await expectLater(recovery.enable(yes), throwsStateError);
      expect(service.enabled, isTrue);
      expect((await recovery.pending())!.reported, isTrue);
      store.failClear = false;
      await recovery.enable(yes);
      expect(api.payloads, hasLength(1));
      expect(store.value, isNull);
    },
  );
  for (final reported in [false, true]) {
    test(
      'interrupted process at reported=$reported only inspects journal until fresh OS success',
      () async {
        store.value = BiometricEnrollmentPending(
          accountId: 'test-account',
          deviceId: 'same-install',
          enabled: true,
          reported: reported,
        ).encode();
        final next = testEnrollment(service, api, store: store);
        expect(await next.pending(), isNotNull);
        expect(api.payloads, isEmpty);
        expect(service.writes, 0);
        await next.enable(yes);
        expect(api.payloads.length, reported ? 0 : 1);
        expect(service.enabled, isTrue);
      },
    );
  }
  test(
    'uncertain timeout cancels transport; late report does not enable; retry retains device ID',
    () async {
      final response = Completer<void>();
      api.gate = () => response.future;
      final r = testEnrollment(
        service,
        api,
        store: store,
        reportTimeout: const Duration(milliseconds: 5),
      );
      await expectLater(r.enable(yes), throwsA(isA<TimeoutException>()));
      expect(api.token!.isCancelled, isTrue);
      expect(service.writes, 0);
      expect(store.value, isNotNull);
      response.complete();
      await Future<void>.delayed(Duration.zero);
      expect(service.writes, 0);
      api.gate = null;
      await r.enable(yes);
      expect(api.payloads[0], api.payloads[1]);
      expect(service.enabled, isTrue);
    },
  );
  test(
    'different screen/coordinator cannot overlap the installation commit',
    () async {
      final response = Completer<void>();
      api.gate = () => response.future;
      final first = recovery.enable(yes);
      await Future<void>.delayed(Duration.zero);
      final second = testEnrollment(service, api, store: store);
      await expectLater(
        second.enable(yes),
        throwsA(isA<BiometricEnrollmentException>()),
      );
      expect(api.payloads, hasLength(1));
      response.complete();
      await first;
    },
  );
  test(
    'revoked session cancels request and cannot write local enable',
    () async {
      var valid = true;
      final revocations = StreamController<void>.broadcast(sync: true);
      final response = Completer<void>();
      api.gate = () => response.future;
      final r = testEnrollment(
        service,
        api,
        store: store,
        lease: () => BiometricEnrollmentLease(
          'test-account',
          () => valid,
          revoked: revocations.stream,
        ),
      );
      final work = r.enable(yes);
      await Future<void>.delayed(Duration.zero);
      final failed = expectLater(
        work,
        throwsA(isA<BiometricEnrollmentException>()),
      );
      valid = false;
      revocations.add(null);
      expect(api.token!.isCancelled, isTrue);
      response.complete();
      await failed;
      expect(service.writes, 0);
      await revocations.close();
    },
  );
  test('session revoked during local write rolls back device access', () async {
    var valid = true;
    service.beforeWrite = (value) async {
      if (value) valid = false;
    };
    final r = testEnrollment(
      service,
      api,
      store: store,
      lease: () => BiometricEnrollmentLease('test-account', () => valid),
    );
    await expectLater(
      r.enable(yes),
      throwsA(isA<BiometricEnrollmentException>()),
    );
    expect(service.enabled, isFalse);
    expect(service.writes, 2);
  });
  test(
    'foreign-account journal cannot be replayed or used to enable new account',
    () async {
      store.value = const BiometricEnrollmentPending(
        accountId: 'other-account',
        deviceId: 'same-install',
        enabled: true,
        reported: true,
      ).encode();
      expect(await recovery.pending(), isNull);
      await expectLater(
        recovery.enable(yes),
        throwsA(isA<BiometricEnrollmentException>()),
      );
      expect(service.writes, 0);
      expect(api.payloads, isEmpty);
    },
  );
  test(
    'corrupt journal fails closed without reporting or changing current preference',
    () async {
      store.value = 'broken';
      service.enabled = true;
      await expectLater(recovery.enable(yes), throwsFormatException);
      expect(service.enabled, isTrue);
      expect(api.payloads, isEmpty);
    },
  );
  test(
    'offline disable removes local access and persists inactive intent; retry needs no OS enable',
    () async {
      service.enabled = true;
      api.fail = true;
      await expectLater(recovery.disable(), throwsStateError);
      expect(service.enabled, isFalse);
      expect((await recovery.pending())!.enabled, isFalse);
      api.fail = false;
      await recovery.disable();
      expect(api.payloads.every((p) => p['isActive'] == false), isTrue);
      expect(store.value, isNull);
    },
  );
  test(
    're-enrollment retains installation ID and never compensates a confirmed enrollment',
    () async {
      await recovery.enable(yes);
      await recovery.enable(yes);
      expect(api.payloads[0], api.payloads[1]);
      expect(api.payloads.every((p) => p['isActive'] == true), isTrue);
    },
  );
  test(
    'existing access is never rewritten or disabled when a re-enrollment session locks',
    () async {
      service.enabled = true;
      var valid = true;
      api.gate = () async {
        valid = false;
      };
      final r = testEnrollment(
        service,
        api,
        store: store,
        lease: () => BiometricEnrollmentLease('test-account', () => valid),
      );
      await expectLater(
        r.enable(yes),
        throwsA(isA<BiometricEnrollmentException>()),
      );
      expect(service.enabled, isTrue);
      expect(service.writes, 0);
      valid = true;
      api.gate = null;
      await r.enable(yes);
      expect(service.enabled, isTrue);
      expect(service.writes, 0);
    },
  );
}
