import 'dart:async';
import 'package:go_router/go_router.dart';
import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'before/lib/app.dart' as legacy;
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
import 'integration_fixture.dart';
void main(){
 WidgetsFlutterBinding.ensureInitialized();dotenv.loadFromString(envString:'AUDIT_FIXTURE=true');configureDependencies(flavorOverride:'dev');
 getIt.allowReassignment=true;getIt.registerSingleton<OfflineCache>(FixtureCache());
 getIt.registerSingleton<AppConfig>(fixtureConfig);
 getIt.registerSingleton<TokenStorage>(FixtureTokens(stored:const bool.fromEnvironment('AUDIT_AUTHENTICATED')));
 getIt.registerSingleton<ApiClient>(FixtureApi());
 getIt.registerSingleton<PushService>(FixturePush());
 getIt.registerSingleton<BiometricService>(FixtureBio());
 runApp(const bool.fromEnvironment('AUDIT_BEFORE') ? const legacy.BondeApp() : const BondeApp());
 Timer(const Duration(seconds:5),(){final context=AppGlobals.navigatorKey.currentContext;if(context!=null)GoRouter.of(context).go(AppRoutes.login);});
}
