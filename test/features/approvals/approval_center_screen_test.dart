import 'dart:async';

import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/network/paginated_response.dart';
import 'package:bonde/core/services/logging_service.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/widgets/skeleton.dart';
import 'package:bonde/features/approvals/approval_center_cubit.dart';
import 'package:bonde/features/approvals/data/approval_item.dart';
import 'package:bonde/features/approvals/data/approvals_repository.dart';
import 'package:bonde/features/approvals/presentation/approval_center_screen.dart';
import 'package:bonde/features/approvals/presentation/widgets/approval_card.dart';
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

PaginatedResponse<ApprovalItem> _page(List<ApprovalItem> items) =>
    PaginatedResponse<ApprovalItem>(
      items: items,
      total: items.length,
      page: 1,
      pageSize: 20,
      totalPages: 1,
    );

void main() {
  late _MockRepo repo;
  late _MockLog log;
  late ApprovalCenterCubit cubit;

  setUp(() {
    registerFinanceConfirmation();
    repo = _MockRepo();
    log = _MockLog();
    when(() => log.error(any(), any(), any())).thenReturn(null);
    when(
      () => repo.list(
        page: any(named: 'page'),
        pageSize: any(named: 'pageSize'),
        filter: any(named: 'filter'),
      ),
    ).thenAnswer((_) async => _page(<ApprovalItem>[]));
    when(
      () => repo.list(page: 1, pageSize: 20, filter: null),
    ).thenAnswer((_) async => _page(<ApprovalItem>[sampleApproval()]));
    when(
      () => repo.list(page: 1, pageSize: 20, filter: 'status:PENDING'),
    ).thenAnswer(
      (_) async => _page(<ApprovalItem>[sampleApproval(id: 'pending_1')]),
    );

    cubit = ApprovalCenterCubit(repo, log);
    getIt.registerLazySingleton<UiFeedbackService>(UiFeedbackService.new);
    addTearDown(() async {
      await cubit.close();
      await getIt.reset();
    });
  });

  Future<void> pumpScreen(WidgetTester tester) async {
    setDesignSize(tester);
    await tester.pumpWidget(
      MaterialApp(
        builder: (_, child) => ownedFinance(child!),
        theme: BondeTheme.dark(),
        scaffoldMessengerKey: AppGlobals.scaffoldMessengerKey,
        home: ApprovalCenterScreen(cubit: cubit),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets('renders the centered tabs and the feed cards', (tester) async {
    when(() => repo.list(page: 1, pageSize: 20, filter: null)).thenAnswer(
      (_) async => _page(<ApprovalItem>[
        sampleApproval(id: 'a1', description: 'Google Play'),
        sampleApproval(
          id: 'a2',
          description: 'Apple Music',
          frequency: ApprovalFrequency.monthly,
          isRecurring: true,
          status: ApprovalStatus.approved,
        ),
        sampleApproval(
          id: 'a3',
          description: 'Alibaba',
          status: ApprovalStatus.declined,
        ),
      ]),
    );

    await pumpScreen(tester);

    expect(find.text('All'), findsOneWidget);
    expect(find.text('Pending'), findsOneWidget);
    expect(find.text('Approved'), findsOneWidget);
    expect(find.text('Declined'), findsOneWidget);
    expect(find.text('Google Play'), findsOneWidget);
    expect(find.text('Apple Music'), findsOneWidget);
    expect(find.text('REQUESTED'), findsNothing);
    expect(find.text('APPROVED'), findsOneWidget);
    expect(find.text('DECLINED'), findsOneWidget);
    expect(find.text('MONTHLY'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the Pending tab refetches with status:PENDING', (tester) async {
    await pumpScreen(tester);
    expect(find.text('Google Play'), findsOneWidget);

    await tester.tap(find.text('Pending'));
    await tester.pumpAndSettle();
    await completeFinanceConfirmation(tester);

    verify(
      () => repo.list(page: 1, pageSize: 20, filter: 'status:PENDING'),
    ).called(1);
    expect(find.text('REQUESTED'), findsNothing);
    expect(find.byType(ApprovalCard), findsOneWidget);
  });

  testWidgets('approving a pending card optimistically re-tints it', (
    tester,
  ) async {
    when(
      () => repo.list(page: 1, pageSize: 20, filter: null),
    ).thenAnswer((_) async => _page(<ApprovalItem>[sampleApproval(id: 'a1')]));
    when(
      () => repo.decide(id: 'a1', approve: true, passcode: '1234'),
    ).thenAnswer(
      (_) async => sampleApproval(id: 'a1', status: ApprovalStatus.approved),
    );

    await pumpScreen(tester);
    await tester.tap(find.text('Approve'));
    await tester.pumpAndSettle();
    await completeFinanceConfirmation(tester);

    verify(
      () => repo.decide(id: 'a1', approve: true, passcode: '1234'),
    ).called(1);
    expect(find.text('APPROVED'), findsOneWidget);
    expect(find.text('Approve'), findsNothing);
  });

  testWidgets('declining a pending card records the decline', (tester) async {
    when(
      () => repo.list(page: 1, pageSize: 20, filter: null),
    ).thenAnswer((_) async => _page(<ApprovalItem>[sampleApproval(id: 'a1')]));
    when(
      () => repo.decide(id: 'a1', approve: false, passcode: '1234'),
    ).thenAnswer(
      (_) async => sampleApproval(id: 'a1', status: ApprovalStatus.declined),
    );

    await pumpScreen(tester);
    await tester.tap(find.text('Decline'));
    await tester.pumpAndSettle();
    await completeFinanceConfirmation(tester);

    verify(
      () => repo.decide(id: 'a1', approve: false, passcode: '1234'),
    ).called(1);
    expect(find.text('DECLINED'), findsOneWidget);
  });

  testWidgets('shows a skeleton while the feed is loading', (tester) async {
    final completer = Completer<PaginatedResponse<ApprovalItem>>();
    when(
      () => repo.list(page: 1, pageSize: 20, filter: null),
    ).thenAnswer((_) => completer.future);

    setDesignSize(tester);
    await tester.pumpWidget(
      MaterialApp(
        builder: (_, child) => ownedFinance(child!),
        theme: BondeTheme.dark(),
        scaffoldMessengerKey: AppGlobals.scaffoldMessengerKey,
        home: ApprovalCenterScreen(cubit: cubit),
      ),
    );
    await tester.pump();

    expect(find.byType(SkeletonBox), findsWidgets);
    expect(find.byType(ApprovalCard), findsNothing);

    completer.complete(_page(<ApprovalItem>[]));
    await tester.pumpAndSettle();
    await completeFinanceConfirmation(tester);

    expect(find.text('No approvals yet'), findsOneWidget);
  });

  testWidgets('shows the empty state for an empty feed', (tester) async {
    when(
      () => repo.list(page: 1, pageSize: 20, filter: null),
    ).thenAnswer((_) async => _page(<ApprovalItem>[]));

    await pumpScreen(tester);

    expect(find.text('No approvals yet'), findsOneWidget);
  });

  testWidgets('a failed load shows the error view and retries', (tester) async {
    when(() => repo.list(page: 1, pageSize: 20, filter: null)).thenThrow(
      const ApiFailure(
        kind: FailureKind.network,
        message: 'No internet connection.',
      ),
    );

    await pumpScreen(tester);

    expect(find.text('Try again'), findsOneWidget);

    when(
      () => repo.list(page: 1, pageSize: 20, filter: null),
    ).thenAnswer((_) async => _page(<ApprovalItem>[sampleApproval()]));
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    await completeFinanceConfirmation(tester);

    expect(find.text('Google Play'), findsOneWidget);
  });
}
