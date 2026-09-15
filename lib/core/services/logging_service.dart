import 'package:injectable/injectable.dart';
import 'package:logger/logger.dart';

/// Central logging facade.
///
/// Wraps `logger` with a single configuration point (level chosen from the
/// build flavor). Crash reporting (Firebase Crashlytics) hooks in here during
/// Phase 12.
@LazySingleton()
class LoggingService {
  LoggingService({Level level = Level.debug}) : _logger = Logger(
          printer: PrettyPrinter(
            methodCount: 1,
            errorMethodCount: 6,
            lineLength: 100,
            colors: false,
          ),
          level: level,
        );

  final Logger _logger;

  void debug(String message, [Object? error, StackTrace? stackTrace]) =>
      _logger.d(message, error: error, stackTrace: stackTrace);

  void info(String message, [Object? error, StackTrace? stackTrace]) =>
      _logger.i(message, error: error, stackTrace: stackTrace);

  void warning(String message, [Object? error, StackTrace? stackTrace]) =>
      _logger.w(message, error: error, stackTrace: stackTrace);

  void error(String message, [Object? error, StackTrace? stackTrace]) =>
      _logger.e(message, error: error, stackTrace: stackTrace);
}