import 'package:bonde/app.dart';
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/notifications/push_service.dart';
import 'package:bonde/core/storage/token_storage.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';

import 'helpers/asset_mock.dart';
import 'helpers/fake_push_service.dart';
import 'helpers/set_design_size.dart';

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

  testWidgets('Bonde boots a session-less user to onboarding, not the shell', (
    tester,
  ) async {
    setDesignSize(tester);
    mockImageAssets(tester);
    await tester.pumpWidget(const BondeApp());
    await tester.pump();

    // No stored tokens, so the cubit resolves to loggedOut and the auth gate
    // sends splash to onboarding rather than into the authenticated shell. This
    // assertion is the regression guard for the `_authGateEnabled` kill-switch
    // that made the app boot straight into the shell with no session at all.
    await tester.pumpAndSettle();

    expect(find.byType(BondeApp), findsOneWidget);
    // The splash sequence finishes on the carousel's first slide; sign-in is
    // reachable from the last one.
    expect(find.text('Your AI Wallet'), findsOneWidget);
    // Nothing shell-shaped may be reachable without a session.
    expect(find.text('Welcome Back'), findsNothing);
  });
}
