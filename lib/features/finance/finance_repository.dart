import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../core/errors/api_failure.dart';
import '../../core/network/api_client.dart';
import '../../core/state/finance_revision.dart';

class FinanceRequestScope {
  FinanceRequestScope({
    required this.cancel,
    required this.isActive,
    required this.owner,
  });
  final CancelToken cancel;
  final bool Function() isActive;
  final String owner;
  void check() {
    if (cancel.isCancelled || !isActive()) {
      throw const ApiFailure(
        kind: FailureKind.cancelled,
        message: 'Banking action no longer belongs to this screen.',
      );
    }
  }
}

final Object _financeScopeKey = Object();
FinanceRequestScope? get activeFinanceHandoff =>
    Zone.current[_financeScopeKey] as FinanceRequestScope?;
Future<T> withFinanceHandoff<T>(
  FinanceRequestScope scope,
  Future<T> Function() action,
) => runZoned(action, zoneValues: {_financeScopeKey: scope});

class FinanceRepository {
  FinanceRepository(this.api, {FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();
  final ApiClient api;
  final FlutterSecureStorage _storage;
  String? _userId;
  FinanceRequestScope? _scope;
  void bindHandoff(FinanceRequestScope scope) {
    _scope = scope;
  }

  Future<Map<String, dynamic>> overview() async {
    final scope = _scope;
    scope?.check();
    final result = (await api.get<Map<String, dynamic>>(
      '/finance/overview',
      cancelToken: scope?.cancel,
    )).data!;
    scope?.check();
    final owner = result['userId'];
    if (owner is! String || (scope != null && owner != scope.owner)) {
      throw const ApiFailure(
        kind: FailureKind.unauthorized,
        message: 'Banking account changed. Reopen setup.',
      );
    }
    _userId = owner;
    return result;
  }

  Future<Map<String, dynamic>> bankConsent() async {
    final scope = _scope;
    scope?.check();
    final result = (await api.get<Map<String, dynamic>>(
      '/finance/identity/bank/consent',
      cancelToken: scope?.cancel,
    )).data!;
    scope?.check();
    return result;
  }

  Future<Map<String, dynamic>> profile() async {
    final scope = _scope;
    scope?.check();
    final result = (await api.get<Map<String, dynamic>>(
      '/profile',
      cancelToken: scope?.cancel,
    )).data!;
    scope?.check();
    return result;
  }

  Future<void> updatePhone(String phone) async {
    final scope = _scope;
    scope?.check();
    await api.patch<void>(
      '/profile',
      data: {'phone': phone},
      cancelToken: scope?.cancel,
    );
    scope?.check();
  }

  Future<List<Map<String, dynamic>>> list(String resource) async {
    final scope = _scope;
    scope?.check();
    final result = (await api.get<List<dynamic>>(
      '/finance/$resource',
      cancelToken: scope?.cancel,
    )).data!.cast<Map<String, dynamic>>();
    scope?.check();
    return result;
  }

  Future<Map<String, dynamic>> post(
    String resource,
    Map<String, dynamic> body,
  ) async {
    final scope = _scope;
    scope?.check();
    final result = (await api.post<Map<String, dynamic>>(
      '/finance/$resource',
      data: body,
      cancelToken: scope?.cancel,
    )).data!;
    scope?.check();
    return result;
  }

  Future<Map<String, dynamic>?> pending() async {
    final scope = _scope;
    scope?.check();
    if (_userId == null) return null;
    final value = await _storage.read(key: 'finance.pending.$_userId');
    scope?.check();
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
    final scope = _scope;
    scope?.check();
    if (_userId == null) await overview();
    scope?.check();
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
    final scope = _scope;
    scope?.check();
    if (_userId == null) await overview();
    scope?.check();
    final storageKey = 'finance.pending.$_userId';
    final encoded = jsonEncode(command);
    final previous = await _storage.read(key: storageKey);
    scope?.check();
    final pending = previous == null
        ? null
        : jsonDecode(previous) as Map<String, dynamic>;
    if (pending != null && pending['command'] == encoded) {
      try {
        final existing = (await api.get<Map<String, dynamic>>(
          '/finance/operation-key/${pending['key']}',
        )).data!;
        scope?.check();
        if ([
          'SUCCEEDED',
          'FAILED',
          'REVERSED',
          'SUPERSEDED',
        ].contains(existing['status'])) {
          await _storage.delete(key: storageKey);
        }
        scope?.check();
        financeRevision.value++;
        return existing;
      } on ApiFailure catch (failure) {
        scope?.check();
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
        scope?.check();
        if (failure.statusCode != 404) rethrow;
        // Fence the old key before replacing it: a delayed original submission
        // must not execute after the new action has started.
        scope?.check();
        operation = (await api.post<Map<String, dynamic>>(
          '/finance/operation-key/${pending['key']}/abandon',
          data: jsonDecode(pending['command'] as String),
        )).data!;
      }
      scope?.check();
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
    scope?.check();
    final proof = await post('proof', {
      'command': command,
      'passcode': passcode,
    });
    scope?.check();
    await _storage.write(
      key: storageKey,
      value: jsonEncode({'command': encoded, 'key': key}),
    );
    scope?.check();
    late final Map<String, dynamic> result;
    try {
      result = (await api.postIdempotent<Map<String, dynamic>>(
        '/finance/operations',
        data: {'command': command, 'proof': proof['proof']},
        key: key,
      )).data!;
    } on ApiFailure catch (failure) {
      scope?.check();
      // Only a definitive rejection plus a missing operation permits discarding
      // the key. Lost responses and server failures remain recoverable.
      if ((failure.statusCode ?? 0) >= 400 && (failure.statusCode ?? 0) < 500) {
        try {
          await api.get<Map<String, dynamic>>('/finance/operation-key/$key');
        } on ApiFailure catch (lookup) {
          scope?.check();
          if (lookup.statusCode == 404) await _storage.delete(key: storageKey);
        }
      }
      rethrow;
    }
    scope?.check();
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
    scope?.check();
    financeRevision.value++;
    return result;
  }

  static String _key() => List.generate(
    24,
    (_) => Random.secure().nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
}
