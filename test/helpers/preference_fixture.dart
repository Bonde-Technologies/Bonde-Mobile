import 'dart:async';
import 'package:dio/dio.dart';
import 'passcode_entry_fakes.dart';

Map<String, dynamic> preferenceFixture() => {
  'theme': 'dark',
  'hideBalances': false,
  'language': 'en',
  'region': 'NG',
  'dateFormat': 'd MMM yyyy',
  'timeZone': 'device',
  'autoLockSeconds': 60,
  'emailNotifications': true,
  'approvalAlerts': true,
  'transactionUpdates': true,
  'spendingAlerts': true,
  'renewalReminders': true,
  'productNews': false,
};

class PreferenceApi extends EntryApi {
  final preferences = preferenceFixture();
  final writes = <Map<String, dynamic>>[];
  int reads = 0;
  Completer<void>? readGate, writeGate;
  Object? readError, writeError;
  bool commitOnError = false;
  @override
  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
  }) async {
    if (path == '/profile/preferences') {
      reads++;
      final snapshot = Map<String, dynamic>.from(preferences);
      await readGate?.future;
      if (readError != null) throw readError!;
      return Response<T>(
        requestOptions: RequestOptions(path: path),
        data: snapshot as T,
      );
    }
    return Response<T>(
      requestOptions: RequestOptions(path: path),
      data:
          (path == '/profile'
                  ? {
                      'id': 'owner',
                      'fullName': 'Example Owner',
                      'email': 'owner@example.test',
                    }
                  : <String, dynamic>{})
              as T,
    );
  }

  @override
  Future<Response<T>> patch<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
    bool showProcessing = true,
  }) async {
    final patch = Map<String, dynamic>.from(data! as Map);
    writes.add(patch);
    await writeGate?.future;
    if (commitOnError) preferences.addAll(patch);
    if (writeError != null) throw writeError!;
    preferences.addAll(patch);
    return Response<T>(
      requestOptions: RequestOptions(path: path),
      data: Map<String, dynamic>.from(preferences) as T,
    );
  }
}
