import 'dart:convert';
import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../core/errors/api_failure.dart';
import '../../core/network/api_client.dart';
import '../../core/state/finance_revision.dart';

class FinanceRepository {
  FinanceRepository(this.api, {FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();
  final ApiClient api;
  final FlutterSecureStorage _storage;
  String? _userId;
  Future<Map<String, dynamic>> overview() async {
    final result = (await api.get<Map<String, dynamic>>(
      '/finance/overview',
    )).data!;
    _userId = result['userId'] as String;
    return result;
  }

  Future<Map<String, dynamic>> bankConsent() async =>
      (await api.get<Map<String, dynamic>>(
        '/finance/identity/bank/consent',
      )).data!;

  Future<Map<String, dynamic>> profile() async =>
      (await api.get<Map<String, dynamic>>('/profile')).data!;

  Future<void> updatePhone(String phone) =>
      api.patch<void>('/profile', data: {'phone': phone});

  Future<List<Map<String, dynamic>>> list(String resource) async =>
      ((await api.get<List<dynamic>>(
        '/finance/$resource',
      )).data!).cast<Map<String, dynamic>>();
  Future<Map<String, dynamic>> post(
    String resource,
    Map<String, dynamic> body,
  ) async => (await api.post<Map<String, dynamic>>(
    '/finance/$resource',
    data: body,
  )).data!;
  Future<Map<String, dynamic>?> pending() async {
    if (_userId == null) return null;
    final value = await _storage.read(key: 'finance.pending.$_userId');
    if (value == null) return null;
    final stored = jsonDecode(value) as Map<String, dynamic>;
    return {
      'command': jsonDecode(stored['command'] as String),
      'key': stored['key'],
    };
  }

  Future<Map<String, dynamic>> quote(Map<String, dynamic> command) =>
      post('quote', command);

  /// Keep the command and key encrypted across network failures and app restarts.
  /// A retry never silently becomes a second allocation or payout.
  static final _inFlight =
      <String, ({String command, Future<Map<String, dynamic>> future})>{};

  Future<Map<String, dynamic>> execute(
    Map<String, dynamic> command,
    String passcode,
  ) async {
    if (_userId == null) await overview();
    final owner = _userId!;
    final encoded = jsonEncode(command);
    final active = _inFlight[owner];
    if (active != null) {
      if (active.command == encoded) return active.future;
      throw const ApiFailure(
        kind: FailureKind.business,
        message:
            'Another financial action is being submitted. Wait for its result.',
      );
    }
    final future = _executeCommand(command, passcode);
    _inFlight[owner] = (command: encoded, future: future);
    try {
      return await future;
    } finally {
      if (identical(_inFlight[owner]?.future, future)) _inFlight.remove(owner);
    }
  }

  Future<Map<String, dynamic>> _executeCommand(
    Map<String, dynamic> command,
    String passcode,
  ) async {
    if (_userId == null) await overview();
    final storageKey = 'finance.pending.$_userId';
    final encoded = jsonEncode(command);
    final previous = await _storage.read(key: storageKey);
    final pending = previous == null
        ? null
        : jsonDecode(previous) as Map<String, dynamic>;
    if (pending != null && pending['command'] == encoded) {
      try {
        final existing = (await api.get<Map<String, dynamic>>(
          '/finance/operation-key/${pending['key']}',
        )).data!;
        if ([
          'SUCCEEDED',
          'FAILED',
          'REVERSED',
          'SUPERSEDED',
        ].contains(existing['status'])) {
          await _storage.delete(key: storageKey);
        }
        financeRevision.value++;
        return existing;
      } on ApiFailure catch (failure) {
        if (failure.statusCode != 404) rethrow;
        // No recorded operation: retry the original key, never a new payment.
      }
    }
    if (pending != null && pending['command'] != encoded) {
      Map<String, dynamic> operation;
      try {
        operation = (await api.get<Map<String, dynamic>>(
          '/finance/operation-key/${pending['key']}',
        )).data!;
      } on ApiFailure catch (failure) {
        if (failure.statusCode != 404) rethrow;
        // Fence the old key before replacing it: a delayed original submission
        // must not execute after the new action has started.
        operation = (await api.post<Map<String, dynamic>>(
          '/finance/operation-key/${pending['key']}/abandon',
          data: jsonDecode(pending['command'] as String),
        )).data!;
      }
      if (![
        'SUCCEEDED',
        'FAILED',
        'REVERSED',
        'SUPERSEDED',
      ].contains(operation['status'])) {
        throw const ApiFailure(
          kind: FailureKind.business,
          message:
              'A previous action is still processing. Refresh its status before starting another.',
        );
      }
    }
    final key = pending?['command'] == encoded
        ? pending!['key'] as String
        : _key();
    final proof = await post('proof', {
      'command': command,
      'passcode': passcode,
    });
    await _storage.write(
      key: storageKey,
      value: jsonEncode({'command': encoded, 'key': key}),
    );
    late final Map<String, dynamic> result;
    try {
      result = (await api.postIdempotent<Map<String, dynamic>>(
        '/finance/operations',
        data: {'command': command, 'proof': proof['proof']},
        key: key,
      )).data!;
    } on ApiFailure catch (failure) {
      // Only a definitive rejection plus a missing operation permits discarding
      // the key. Lost responses and server failures remain recoverable.
      if ((failure.statusCode ?? 0) >= 400 && (failure.statusCode ?? 0) < 500) {
        try {
          await api.get<Map<String, dynamic>>('/finance/operation-key/$key');
        } on ApiFailure catch (lookup) {
          if (lookup.statusCode == 404) await _storage.delete(key: storageKey);
        }
      }
      rethrow;
    }
    if ([
      'SUCCEEDED',
      'FAILED',
      'REVERSED',
      'SUPERSEDED',
    ].contains(result['status'])) {
      await _storage.delete(key: storageKey);
    } else {
      await _storage.write(
        key: storageKey,
        value: jsonEncode({
          'command': encoded,
          'key': key,
          'operationId': result['id'],
        }),
      );
    }
    financeRevision.value++;
    return result;
  }

  static String _key() => List.generate(
    24,
    (_) => Random.secure().nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
}
