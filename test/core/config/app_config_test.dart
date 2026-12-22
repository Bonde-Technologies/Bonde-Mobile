import 'package:bonde/core/config/app_config.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const expectedApi = String.fromEnvironment(
    'API_URL',
    defaultValue: 'https://api.usebonde.com/api',
  );
  const expectedFlavor = String.fromEnvironment('APP_ENV', defaultValue: 'dev');
  setUp(() {
    dotenv.loadFromString(
      envString: 'API_URL=https://api.usebonde.com/api\nAPP_ENV=dev',
    );
  });

  test('platform fallback reads build defines or actual env values', () {
    final config = AppConfig.fromEnvironment();
    expect(config.flavor, AppFlavor.fromName(expectedFlavor));
    expect(config.apiBaseUrl, expectedApi);
  });

  test(
    'native Android configuration and explicit overrides keep precedence',
    () {
      const native = FlavorConfig(
        apiUrl: 'https://native.example/api',
        flavor: 'prod',
      );
      final config = AppConfig.fromEnvironment(platformConfig: native);
      expect(config.flavor, AppFlavor.prod);
      expect(config.apiBaseUrl, 'https://native.example/api');
      expect(
        AppConfig.fromEnvironment(
          platformConfig: native,
          flavorOverride: 'dev',
        ).flavor,
        AppFlavor.dev,
      );
    },
  );

  test('empty flavor overrides fall through to the configured environment', () {
    expect(
      AppConfig.fromEnvironment(flavorOverride: '').flavor,
      AppFlavor.fromName(expectedFlavor),
    );
  });
}
