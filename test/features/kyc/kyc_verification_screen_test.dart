import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/services/logging_service.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/utils/responsive.dart';
import 'package:bonde/features/kyc/data/kyc_repository.dart';
import 'package:bonde/features/kyc/data/kyc_status.dart';
import 'package:bonde/features/kyc/kyc_cubit.dart';
import 'package:bonde/features/kyc/presentation/kyc_verification_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/asset_mock.dart';

class _MockKycRepository extends Mock implements KycRepository {}

class _MockLoggingService extends Mock implements LoggingService {}

const KycStatus _pending = KycStatus(
  status: 'PENDING',
  bvnVerified: false,
  ninVerified: false,
  identityVerified: false,
);

const KycStatus _verified = KycStatus(
  status: 'VERIFIED',
  bvnVerified: true,
  ninVerified: false,
  identityVerified: true,
);

void main() {
  late _MockKycRepository repository;
  late _MockLoggingService log;
  late KycCubit cubit;

  setUp(() {
    repository = _MockKycRepository();
    log = _MockLoggingService();
    cubit = KycCubit(repository, log);
    when(() => log.error(any(), any(), any())).thenReturn(null);
  });

  tearDown(() async => cubit.close());

  Future<void> pump(WidgetTester tester) async {
    tester.view.physicalSize = BondeMetrics.designSize;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    mockImageAssets(tester);
    await tester.pumpWidget(
      MaterialApp(
        theme: BondeTheme.dark(),
        home: KycVerificationScreen(cubit: cubit),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shows the form when the identity is unverified', (tester) async {
    when(repository.status).thenAnswer((_) async => _pending);

    await pump(tester);

    expect(find.text('Your BVN & NIN Details'), findsOneWidget);
    expect(find.text('BVN'), findsOneWidget);
    expect(find.text('NIN'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);
  });

  testWidgets('rejects identifiers that are not 11 digits', (tester) async {
    when(repository.status).thenAnswer((_) async => _pending);
    await pump(tester);

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(find.text('Enter your BVN'), findsOneWidget);
    expect(find.text('Enter your NIN'), findsOneWidget);
    verifyNever(
      () => repository.verify(
        bvn: any(named: 'bvn'),
        nin: any(named: 'nin'),
      ),
    );
  });

  testWidgets('shows the verified sheet after a successful submit', (
    tester,
  ) async {
    when(repository.status).thenAnswer((_) async => _pending);
    when(
      () => repository.verify(
        bvn: any(named: 'bvn'),
        nin: any(named: 'nin'),
      ),
    ).thenAnswer((_) async => _verified);
    await pump(tester);

    await tester.enterText(find.byType(TextField).at(0), '12345678901');
    await tester.enterText(find.byType(TextField).at(1), '98765432109');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(find.text('Identity verified'), findsOneWidget);
    expect(find.text('Verification complete'), findsOneWidget);
    expect(find.text('In progress'), findsNothing);
  });

  testWidgets('shows the confirmed state when already verified', (
    tester,
  ) async {
    when(repository.status).thenAnswer((_) async => _verified);

    await pump(tester);

    expect(find.text('You are verified'), findsOneWidget);
    expect(find.text('Continue'), findsNothing);
  });

  testWidgets('surfaces a rejected attempt inline', (tester) async {
    when(repository.status).thenAnswer((_) async => _pending);
    when(
      () => repository.verify(
        bvn: any(named: 'bvn'),
        nin: any(named: 'nin'),
      ),
    ).thenThrow(
      const ApiFailure(kind: FailureKind.server, message: 'BVN not found'),
    );
    await pump(tester);

    await tester.enterText(find.byType(TextField).at(0), '12345678901');
    await tester.enterText(find.byType(TextField).at(1), '98765432109');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(find.text('BVN not found'), findsOneWidget);
    expect(find.text('Document submitted'), findsNothing);
  });
  testWidgets('a failed verification response never presents a success sheet', (
    tester,
  ) async {
    when(repository.status).thenAnswer((_) async => _pending);
    when(
      () => repository.verify(
        bvn: any(named: 'bvn'),
        nin: any(named: 'nin'),
      ),
    ).thenAnswer((_) async => const KycStatus(status: 'FAILED'));
    await pump(tester);
    await tester.enterText(find.byType(TextField).at(0), '12345678901');
    await tester.enterText(find.byType(TextField).at(1), '98765432109');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'We could not verify your BVN. Check your details and try again.',
      ),
      findsOneWidget,
    );
    expect(find.text('Document submitted'), findsNothing);
    expect(find.text('Identity verified'), findsNothing);
  });
}
