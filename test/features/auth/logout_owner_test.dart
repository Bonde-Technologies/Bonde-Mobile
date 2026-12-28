import 'dart:async';
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/notifications/push_session_sync.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/passcode/data/passcode_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import '../../../docs/ui-audit/mobile/segments/28-mobile-integration-signoff/harness/integration_fixture.dart';

class Sync extends Mock implements PushSessionSync {}

class Passcodes extends Mock implements PasscodeRepository {}

void main() {
  test('late push unregister cannot log out a replacement session', () async {
    final api = FixtureApi(), tokens = FixtureTokens();
    final sync = Sync(), codes = Passcodes();
    final gate = Completer<void>();
    when(sync.stop).thenAnswer((_) => gate.future);
    when(codes.hasPasscode).thenAnswer((_) async => true);
    getIt.registerSingleton<PushSessionSync>(sync);
    addTearDown(getIt.reset);
    final session = SessionCubit(
      tokenStorage: tokens,
      apiClient: api,
      passcodeRepository: codes,
    );
    addTearDown(session.close);
    await Future<void>.delayed(Duration.zero);
    await session.onAuthSuccess(
      accessToken: 'fixture-old',
      refreshToken: 'fixture-refresh',
      expiry: DateTime(2030),
    );
    await Future<void>.delayed(Duration.zero);
    final logout = session.logout();
    await Future<void>.delayed(Duration.zero);
    api.account = 'replacement';
    await session.onAuthSuccess(
      accessToken: 'fixture-new',
      refreshToken: 'fixture-new-refresh',
      expiry: DateTime(2030),
    );
    gate.complete();
    await logout;
    expect(api.writes, isNot(contains('/auth/logout')));
    expect(tokens.stored, true);
  });
}
