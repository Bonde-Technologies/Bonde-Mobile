import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'app.dart';
import 'core/bloc/bonde_bloc_observer.dart';
import 'core/di/di.dart';
import 'core/services/logging_service.dart';
import 'core/storage/offline_cache.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Load `.env` before DI so AppConfig can read values at registration time.
  await dotenv.load(fileName: '.env');

  configureDependencies();

  // Top-level bloc lifecycle logging.
  Bloc.observer = BondeBlocObserver(getIt<LoggingService>());

  // Warm up the offline cache box.
  await getIt<OfflineCache>().init();

  runApp(const BondeApp());
}
