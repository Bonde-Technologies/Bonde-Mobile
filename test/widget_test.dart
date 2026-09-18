import 'package:bonde/app.dart';
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/notifications/push_service.dart';
import 'package:bonde/core/storage/token_storage.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';

import 'helpers/asset_mock.dart';
import 'helpers/fake_push_service.dart';

/// In-memory [TokenStorage] so the smoke test never touches the platform
/// plugins (secure storage / shared prefs).
class _FakeTokenStorage implements TokenStorage {
  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
    required DateTime expiry,
  }) async {}

  @override
  Future<String?> readAccessToken() async => null;

  @override
  Future<String?> readRefreshToken() async => null;

  @override
  Future<DateTime?> readExpiry() async => null;

  @override
  Future<void> clearAll() async {}
}

void main() {
  setUpAll(() async {
    await dotenv.load();
    configureDependencies();
    final di = GetIt.instance;
    di.allowReassignment = true;
    di.registerLazySingleton<TokenStorage>(_FakeTokenStorage.new);
    di.registerLazySingleton<PushService>(FakePushService.new);
  });

  testWidgets('Bonde renders', (tester) async {
    mockImageAssets(tester);
    await tester.pumpWidget(const BondeApp());
    await tester.pump();

    // Splash plays first, then auto-advances into the authenticated shell.
    expect(find.text('AI-POWERED WALLET'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    expect(find.byType(BondeApp), findsOneWidget);
    expect(find.text('Home'), findsWidgets);
  });
}
