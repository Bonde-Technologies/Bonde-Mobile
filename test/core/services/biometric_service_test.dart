import 'dart:async';

import 'package:bonde/core/services/app_processing.dart';
import 'package:bonde/core/services/biometric_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('plugins.flutter.io/local_auth');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late LocalAuthBiometricService service;
  setUp(
    () => service = LocalAuthBiometricService(const FlutterSecureStorage()),
  );
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test(
    'availability updates after enrolling or removing device biometrics',
    () async {
      var enrolled = <String>['undefined'];
      messenger.setMockMethodCallHandler(
        channel,
        (call) async => switch (call.method) {
          'getAvailableBiometrics' => enrolled,
          'isDeviceSupported' => true,
          _ => null,
        },
      );
      expect(await service.isBiometricAvailable(), isFalse);
      enrolled = ['face'];
      expect(await service.isBiometricAvailable(), isTrue);
      enrolled = [];
      expect(await service.isBiometricAvailable(), isFalse);
    },
  );

  test('native prompt errors release processing and allow a retry', () async {
    final result = Completer<bool>();
    messenger.setMockMethodCallHandler(channel, (_) => result.future);
    final authentication = service.authenticate(reason: 'Unlock Bonde');
    expect(BiometricService.isAuthenticating, isTrue);
    expect(AppProcessing.instance.isProcessing, isTrue);
    expect(await service.authenticate(reason: 'Duplicate prompt'), isFalse);
    result.completeError(PlatformException(code: 'LockedOut'));
    expect(await authentication, isFalse);
    expect(BiometricService.isAuthenticating, isFalse);
    expect(AppProcessing.instance.isProcessing, isFalse);
    messenger.setMockMethodCallHandler(channel, (_) async => true);
    expect(await service.authenticate(reason: 'Try again'), isTrue);
    expect(BiometricService.isAuthenticating, isFalse);
  });

  test(
    'an unsupported platform returns unavailable instead of throwing',
    () async {
      messenger.setMockMethodCallHandler(
        channel,
        (_) async => throw MissingPluginException(),
      );
      expect(await service.isBiometricAvailable(), isFalse);
      expect(await service.authenticate(reason: 'Unlock Bonde'), isFalse);
      expect(AppProcessing.instance.isProcessing, isFalse);
    },
  );
}
