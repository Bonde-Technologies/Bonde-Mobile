// Local disposable-emulator entry point. Never imported by the production app.
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:bonde/app.dart';
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/storage/offline_cache.dart';
import 'package:bonde/core/config/app_config.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/storage/token_storage.dart';
import 'package:bonde/core/notifications/push_service.dart';
import 'package:bonde/core/services/biometric_service.dart';
import '../../28-mobile-integration-signoff/harness/integration_fixture.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  dotenv.loadFromString(envString: 'AUDIT_FIXTURE=true');
  configureDependencies(flavorOverride: 'dev');
  getIt.allowReassignment = true;
  getIt.registerSingleton<OfflineCache>(FixtureCache());
  getIt.registerSingleton<AppConfig>(fixtureConfig);
  getIt.registerSingleton<TokenStorage>(
    FixtureTokens(stored: const bool.fromEnvironment('AUDIT_AUTHENTICATED')),
  );
  getIt.registerSingleton<ApiClient>(FixtureApi());
  getIt.registerSingleton<PushService>(FixturePush());
  getIt.registerSingleton<BiometricService>(FixtureBio());
  const storage = FlutterSecureStorage();
  const probeKey = 'bonde.audit40.probe';
  await storage.write(key: probeKey, value: 'disposable-test-value');
  debugPrint(
    'GAP40_NATIVE secure_storage_round_trip=${await storage.read(key: probeKey) == 'disposable-test-value'}',
  );
  await storage.delete(key: probeKey);
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString(probeKey, 'disposable-test-value');
  await prefs.reload();
  debugPrint(
    'GAP40_NATIVE preferences_round_trip=${prefs.getString(probeKey) == 'disposable-test-value'}',
  );
  await prefs.remove(probeKey);
  final capability = await LocalAuthBiometricService(storage).checkCapability();
  debugPrint(
    'GAP40_NATIVE capability_ready=${capability.ready} issue=${capability.issue?.name}',
  );
  runApp(const BondeApp());
}
