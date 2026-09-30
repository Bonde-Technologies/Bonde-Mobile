import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'app.dart';
import 'core/bloc/bonde_bloc_observer.dart';
import 'core/config/app_config.dart';
import 'core/di/di.dart';
import 'core/services/logging_service.dart';
import 'core/storage/offline_cache.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Load `.env` before DI so AppConfig can read values at registration time.
  await dotenv.load(fileName: '.env');

  // Per-flavor values baked into the binary by the host (Android reads
  // `BuildConfig` through a MethodChannel). Must resolve before
  // configureDependencies, which builds AppConfig synchronously.
  final flavorConfig = await FlavorConfig.load();

  // FlutterFire — crash reporting hooks installed before any app code runs.
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  final crashlytics = FirebaseCrashlytics.instance;
  await crashlytics.setCrashlyticsCollectionEnabled(!kDebugMode);

  FlutterError.onError = (details) {
    crashlytics.recordFlutterError(details);
    FlutterError.presentError(details);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    crashlytics.recordError(error, stack, fatal: true);
    return true;
  };

  configureDependencies(platformConfig: flavorConfig);

  // Top-level bloc lifecycle logging.
  Bloc.observer = BondeBlocObserver(getIt<LoggingService>());

  // Warm up the offline cache box.
  await getIt<OfflineCache>().init();

  runApp(const BondeApp());
}
