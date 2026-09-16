import 'package:injectable/injectable.dart';
import 'package:logger/logger.dart';

/// Central logging facade.
///
/// Wraps `logger` with a single configuration point. Crash reporting (Firebase
/// Crashlytics) hooks in during Phase 12 via error handlers in `main()`.
@LazySingleton()
class LoggingService {
  LoggingService() : _logger = Logger(
          printer: PrettyPrinter(
            methodCount: 1,
            errorMethodCount: 6,
            lineLength: 100,
            colors: false,
          ),
          level: Level.debug,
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