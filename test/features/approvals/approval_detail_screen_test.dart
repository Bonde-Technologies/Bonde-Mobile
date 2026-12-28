import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/services/logging_service.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/approvals/approval_detail_cubit.dart';
import 'package:bonde/features/approvals/data/approval_item.dart';
import 'package:bonde/features/approvals/data/approvals_repository.dart';
import 'package:bonde/features/approvals/presentation/approval_detail_screen.dart';
import 'package:bonde/features/approvals/presentation/widgets/approval_action_buttons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/finance_confirmation.dart';
import '../../helpers/finance_owner_fixture.dart';
import '../../helpers/set_design_size.dart';
import 'approval_samples.dart';

final GetIt getIt = GetIt.instance;

class _MockRepo extends Mock implements ApprovalsRepository {}

class _MockLog extends Mock implements LoggingService {}

void main() {
  late _MockRepo repo;
  late _MockLog log;
  late ApprovalDetailCubit cubit;

  setUp(() {
    registerFinanceConfirmation();
    repo = _MockRepo();
    log = _MockLog();
    when(() => log.error(any(), any(), any())).thenReturn(null);

    cubit = ApprovalDetailCubit(repo, log);
    getIt.registerLazySingleton<UiFeedbackService>(UiFeedbackService.new);
    addTearDown(() async {
      await cubit.close();
      await getIt.reset();
    });
  });

  Future<void> pumpDetail(
    WidgetTester tester, {
    required ApprovalItem item,
  }) async {
    setDesignSize(tester);
    when(() => repo.get('approval_1')).thenAnswer((_) async => item);
    await tester.pumpWidget(
      MaterialApp(
        builder: (_, child) => ownedFinance(child!),
        theme: BondeTheme.dark(),
        scaffoldMessengerKey: AppGlobals.scaffoldMessengerKey,
        navigatorKey: AppGlobals.navigatorKey,
        home: ApprovalDetailScreen(approvalId: 'approval_1', cubit: cubit),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets('a renewal shows the orange banner and recurring estimate', (
    tester,
  ) async {
    await pumpDetail(
      tester,
      item: sampleApproval(
        description: 'Apple Music',
        frequency: ApprovalFrequency.monthly,
        isRecurring: true,
        renewalDate: DateTime.utc(2026, 10, 1),
        amount: '14.00',
      ),
    );

    expect(find.text('Renewal Approval'), findsOneWidget);
    expect(find.text('Upcoming Renewal'), findsOneWidget);
    expect(find.text('Renews on 01 Oct 2026'), findsOneWidget);
    expect(find.text('Apple Music'), findsOneWidget);
    expect(find.text('Recurring cost estimate'), findsNothing);
    expect(find.textContaining('Estimated annual cost'), findsNothing);
    expect(find.text('Approve Request'), findsOneWidget);
    expect(find.text('AI Context & Recommendation'), findsNothing);
  });

  testWidgets(
    'a security review shows the yellow banner, risks and verify CTA',
    (tester) async {
      await pumpDetail(
        tester,
        item: sampleApproval(thresholdWarning: true, amount: '120.00'),
      );

      expect(find.text('Security Review'), findsOneWidget);
      expect(find.text('Purchase approval required'), findsOneWidget);
      expect(
        find.text('Why does this purchase need approval?'),
        findsOneWidget,
      );
      expect(find.text('Verify & Approve'), findsOneWidget);
      expect(find.text('Approve Request'), findsNothing);
      expect(find.text('Enter your transaction passcode'), findsOneWidget);
    },
  );

  testWidgets(
    'security approval controls wrap on a small phone with large text',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 568));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          theme: BondeTheme.dark(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          ),
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ApprovalActionButtons(
                item: sampleApproval(thresholdWarning: true),
                onApprove: () {},
                onDecline: () {},
              ),
            ),
          ),
        ),
      );
      expect(find.text('Verify & Approve'), findsOneWidget);
      expect(find.text('Enter your transaction passcode'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('a purchase renders the one-time header and payment details', (
    tester,
  ) async {
    await pumpDetail(tester, item: sampleApproval());

    expect(find.text('Purchase Approval'), findsOneWidget);
    expect(find.text('One-Time Purchase'), findsOneWidget);
    expect(find.text('Upcoming Renewal'), findsNothing);
    expect(find.text('Payment Details'), findsOneWidget);
    expect(find.text('Card to charge'), findsOneWidget);
    expect(find.text('Virtual •••• 4829'), findsOneWidget);
    expect(find.text('Request amount'), findsOneWidget);
    expect(find.text('ONE-TIME PURCHASE'), findsOneWidget);
  });

  testWidgets('approving hides the buttons and shows the APPROVED chip', (
    tester,
  ) async {
    when(
      () => repo.decide(id: 'approval_1', approve: true, passcode: '1234'),
    ).thenAnswer((_) async => sampleApproval(status: ApprovalStatus.approved));
    await pumpDetail(tester, item: sampleApproval());

    await tester.ensureVisible(find.text('Approve Request'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Approve Request'));
    await tester.pumpAndSettle();
    await completeFinanceConfirmation(tester);

    verify(
      () => repo.decide(id: 'approval_1', approve: true, passcode: '1234'),
    ).called(1);
    expect(find.text('APPROVED'), findsOneWidget);
    expect(find.byType(ApprovalActionButtons), findsNothing);
  });

  testWidgets('declining shows the DECLINED chip', (tester) async {
    when(
      () => repo.decide(id: 'approval_1', approve: false, passcode: '1234'),
    ).thenAnswer((_) async => sampleApproval(status: ApprovalStatus.declined));
    await pumpDetail(tester, item: sampleApproval());

    await tester.ensureVisible(find.text('Decline'));
    await tester.tap(find.text('Decline'));
    await tester.pumpAndSettle();
    await completeFinanceConfirmation(tester);

    verify(
      () => repo.decide(id: 'approval_1', approve: false, passcode: '1234'),
    ).called(1);
    expect(find.text('DECLINED'), findsOneWidget);
  });

  testWidgets('a failed load shows the error view and retries', (tester) async {
    setDesignSize(tester);
    when(() => repo.get('approval_1')).thenThrow(
      const ApiFailure(
        kind: FailureKind.network,
        message: 'No internet connection.',
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        builder: (_, child) => ownedFinance(child!),
        theme: BondeTheme.dark(),
        scaffoldMessengerKey: AppGlobals.scaffoldMessengerKey,
        navigatorKey: AppGlobals.navigatorKey,
        home: ApprovalDetailScreen(approvalId: 'approval_1', cubit: cubit),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Try again'), findsOneWidget);

    when(
      () => repo.get('approval_1'),
    ).thenAnswer((_) async => sampleApproval());
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    await completeFinanceConfirmation(tester);

    expect(find.text('Google Play'), findsOneWidget);
  });
}
