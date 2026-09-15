import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'app.dart';
import 'core/di/di.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Load `.env` before DI so AppConfig can read values at registration time.
  await dotenv.load(fileName: '.env');

  configureDependencies();

  runApp(const BondeApp());
}