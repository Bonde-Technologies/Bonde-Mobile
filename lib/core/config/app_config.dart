import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Build flavors for the app.
enum AppFlavor {
  dev('dev'),
  stage('stage'),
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
/// Merge priority: `--dart-define` › `.env` › defaults.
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

  /// See [EnvKeys] for supported overrides.
  factory AppConfig.fromEnvironment({String? flavorOverride}) {
    const apiUrl = String.fromEnvironment('API_URL');
    const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
    const socketUrl = String.fromEnvironment('SOCKET_URL');
    final flavor = AppFlavor.fromName(
      flavorOverride ?? EnvKeys.flavor,
    );

    return AppConfig(
      apiBaseUrl: apiUrl.isNotEmpty
          ? apiUrl
          : _fromDotEnv(EnvKeys.apiUrl, defaultApiUrl),
      supabaseUrl: supabaseUrl.isNotEmpty
          ? supabaseUrl
          : _fromDotEnv(EnvKeys.supabaseUrl, ''),
      socketUrl: socketUrl.isNotEmpty
          ? socketUrl
          : _fromDotEnv(EnvKeys.socketUrl, ''),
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

  @override
  String toString() =>
      'AppConfig(flavor: $flavor, api: $apiBaseUrl, socket: $socketUrl)';
}

/// Keys used by [AppConfig] + `.env`.
abstract final class EnvKeys {
  static const apiUrl = 'API_URL';
  static const supabaseUrl = 'SUPABASE_URL';
  static const socketUrl = 'SOCKET_URL';
  static const flavor = 'APP_ENV';
}