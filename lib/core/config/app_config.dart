import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:injectable/injectable.dart';

/// Build flavors for the app.
enum AppFlavor {
  dev('dev'),
  prod('prod');

  const AppFlavor(this.name);

  final String name;

  static AppFlavor fromName(String? name) => AppFlavor.values.firstWhere(
    (f) => f.name == name,
    orElse: () => AppFlavor.prod,
  );
}

/// Application-wide configuration.
///
/// Merge priority: Gradle per-flavor `BuildConfig` › `--dart-define` ›
/// `.env` › defaults.
/// Never store secrets here — this map is baked into the binary.
@immutable
class AppConfig {
  const AppConfig({
    required this.apiBaseUrl,
    required this.supabaseUrl,
    required this.socketUrl,
    required this.flavor,
    required this.appName,
  });

  /// See [EnvKeys] for supported overrides, and [FlavorConfig] for the
  /// per-flavor values the host platform bakes in.
  factory AppConfig.fromEnvironment({
    String? flavorOverride,
    FlavorConfig platformConfig = const FlavorConfig(),
  }) {
    const apiUrl = String.fromEnvironment('API_URL');
    const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
    const socketUrl = String.fromEnvironment('SOCKET_URL');
    const environmentFlavor = String.fromEnvironment('APP_ENV');

    final flavor = AppFlavor.fromName(
      _firstNonEmpty([
        flavorOverride,
        platformConfig.flavor,
        appFlavor,
        environmentFlavor,
        _fromDotEnv(EnvKeys.flavor, ''),
      ], 'prod'),
    );

    return AppConfig(
      apiBaseUrl: _firstNonEmpty([
        platformConfig.apiUrl,
        apiUrl,
        _fromDotEnv(EnvKeys.apiUrl, ''),
      ], defaultApiUrl),
      supabaseUrl: _firstNonEmpty([
        platformConfig.supabaseUrl,
        supabaseUrl,
        _fromDotEnv(EnvKeys.supabaseUrl, ''),
      ], ''),
      socketUrl: _firstNonEmpty([
        platformConfig.socketUrl,
        socketUrl,
        _fromDotEnv(EnvKeys.socketUrl, ''),
      ], ''),
      flavor: flavor,
      appName: 'Bonde',
    );
  }

  final String apiBaseUrl;
  final String supabaseUrl;
  final String socketUrl;
  final AppFlavor flavor;
  final String appName;

  bool get isProduction => flavor == AppFlavor.prod;

  static const String defaultApiUrl = 'http://localhost:3001/api';

  static String _fromDotEnv(String key, String fallback) {
    final value = dotenv.env[key];
    return (value == null || value.isEmpty) ? fallback : value;
  }

  static String _firstNonEmpty(List<String?> candidates, String fallback) {
    for (final candidate in candidates) {
      if (candidate != null && candidate.isNotEmpty) return candidate;
    }
    return fallback;
  }

  @override
  String toString() =>
      'AppConfig(flavor: $flavor, api: $apiBaseUrl, socket: $socketUrl)';
}

/// Values baked in by the host platform at build time.
///
/// Android supplies these from `BuildConfig` fields declared per flavor in
/// `android/app/build.gradle.kts`, read through a [MethodChannel] implemented
/// in `MainActivity.kt`. `String.fromEnvironment` only observes
/// `--dart-define`, which cannot vary per Gradle flavor on its own, and the
/// API host is exactly the value that must differ between dev and prod.
///
/// [load] must complete before the DI graph is configured, so platforms that
/// do not implement the channel simply return the empty default and
/// [AppConfig] falls through to `--dart-define` / `.env`.
@immutable
class FlavorConfig {
  const FlavorConfig({
    this.apiUrl,
    this.supabaseUrl,
    this.socketUrl,
    this.flavor,
  });

  final String? apiUrl;
  final String? supabaseUrl;
  final String? socketUrl;
  final String? flavor;

  static const MethodChannel _channel = MethodChannel('bonde/flavor_config');

  /// Reads the host's build configuration, returning the empty default on any
  /// platform or failure. Never throws: a missing config must degrade to the
  /// documented fallbacks rather than prevent the app from starting.
  static Future<FlavorConfig> load() async {
    try {
      final raw = await _channel.invokeMapMethod<String, String>(
        'getFlavorConfig',
      );
      if (raw == null) return const FlavorConfig();
      return FlavorConfig(
        apiUrl: raw['apiUrl'],
        supabaseUrl: raw['supabaseUrl'],
        socketUrl: raw['socketUrl'],
        flavor: raw['flavor'],
      );
    } on MissingPluginException {
      // Platform has no handler registered (iOS, tests, desktop).
      return const FlavorConfig();
    } on Exception {
      return const FlavorConfig();
    }
  }
}

/// Bootstrap overrides handed to `configureDependencies` before the DI graph
/// is built.
///
/// [AppConfig] depends on `.env` and on host-baked per-flavor values that
/// injectable cannot see, so it is registered through a factory that reads this
/// holder. Populate it before `$initGetIt`; the factory itself stays lazy, so
/// `AppConfig.fromEnvironment` only runs on first resolution — after
/// `dotenv.load()` has completed.
abstract final class AppConfigBootstrap {
  static String? flavorOverride;
  static FlavorConfig platformConfig = const FlavorConfig();
}

/// Injectable factory for [AppConfig], registered under the `AppConfig` type.
///
/// Lives in a `@module` because `AppConfig`'s values come from `.env` and the
/// host platform — neither of which injectable can read — so it has to be built
/// in code. The getter is lazy, so [AppConfig.fromEnvironment] only runs on
/// first resolution, after `dotenv.load()` has completed.
@module
abstract class AppConfigModule {
  @lazySingleton
  AppConfig get appConfig => AppConfig.fromEnvironment(
    flavorOverride: AppConfigBootstrap.flavorOverride,
    platformConfig: AppConfigBootstrap.platformConfig,
  );
}

/// Keys used by [AppConfig] + `.env`.
abstract final class EnvKeys {
  static const apiUrl = 'API_URL';
  static const supabaseUrl = 'SUPABASE_URL';
  static const socketUrl = 'SOCKET_URL';
  static const flavor = 'APP_ENV';
}
