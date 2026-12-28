import 'dart:async';

import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/network/paginated_response.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/logging_service.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/approvals/approval_center_cubit.dart';
import 'package:bonde/features/approvals/approval_detail_cubit.dart';
import 'package:bonde/features/approvals/data/approval_item.dart';
import 'package:bonde/features/approvals/data/approvals_repository.dart';
import 'package:bonde/features/approvals/presentation/approval_center_screen.dart';
import 'package:bonde/features/approvals/presentation/approval_detail_screen.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/passcode/presentation/enter_passcode_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/finance_confirmation.dart';
import '../../helpers/passcode_entry_fakes.dart';
import '../../helpers/set_design_size.dart';
import 'approval_samples.dart';

class Repo extends Mock implements ApprovalsRepository {}

class Log extends Mock implements LoggingService {}

PaginatedResponse<ApprovalItem> page(
  List<ApprovalItem> items, {
  bool more = false,
  int current = 1,
}) => PaginatedResponse(
  items: items,
  total: items.length,
  page: current,
  pageSize: 20,
  totalPages: more ? current + 1 : current,
);
void main() {
  late Repo repo;
  late Log log;
  late EntrySession session;
  setUp(() {
    repo = Repo();
    log = Log();
    session = EntrySession(unlocked: true, id: 'approval-owner');
    when(() => log.error(any(), any(), any())).thenReturn(null);
    registerFinanceConfirmation();
    GetIt.instance.registerSingleton<UiFeedbackService>(UiFeedbackService());
  });
  tearDown(() async {
    await session.close();
    await GetIt.instance.reset();
  });
  test(
    'pending filter removes a confirmed decision and restarts paging without a gap',
    () async {
      final cubit = ApprovalCenterCubit(repo, log);
      addTearDown(cubit.close);
      final a = sampleApproval(id: 'a'),
          b = sampleApproval(id: 'b'),
          c = sampleApproval(id: 'c');
      when(
        () => repo.list(page: 1, pageSize: 20, filter: 'status:PENDING'),
      ).thenAnswer((_) async => page([a, b], more: true));
      when(
        () => repo.decide(id: 'a', approve: true, passcode: '1234'),
      ).thenAnswer((_) async => a.copyWith(status: ApprovalStatus.approved));
      await cubit.load(filter: 'status:PENDING');
      expect(await cubit.decide(a, approve: true, passcode: '1234'), true);
      expect((cubit.state as ApprovalCenterLoaded).items.map((i) => i.id), [
        'b',
      ]);
      when(
        () => repo.list(page: 1, pageSize: 20, filter: 'status:PENDING'),
      ).thenAnswer((_) async => page([b, c], more: true));
      await cubit.loadMore();
      expect((cubit.state as ApprovalCenterLoaded).items.map((i) => i.id), [
        'b',
        'c',
      ]);
    },
  );
  test('shared list discards detached account response', () async {
    final cubit = ApprovalCenterCubit(repo, log);
    addTearDown(cubit.close);
    final gate = Completer<PaginatedResponse<ApprovalItem>>();
    when(
      () => repo.list(page: 1, pageSize: 20, filter: null),
    ).thenAnswer((_) => gate.future);
    final token = Object();
    cubit.attachOwner(token, 'first', 1, () => true);
    final pending = cubit.load();
    cubit.detachOwner(token);
    gate.complete(page([sampleApproval()]));
    await pending;
    expect(cubit.state, isA<ApprovalCenterInitial>());
  });
  test(
    'old list decision cannot publish into or unlock a new owner action',
    () async {
      final cubit = ApprovalCenterCubit(repo, log);
      addTearDown(cubit.close);
      final a = sampleApproval(id: 'a'), b = sampleApproval(id: 'b');
      final old = Completer<ApprovalItem>(), fresh = Completer<ApprovalItem>();
      when(
        () => repo.list(page: 1, pageSize: 20, filter: null),
      ).thenAnswer((_) async => page([a]));
      when(
        () => repo.decide(id: 'a', approve: true, passcode: '1234'),
      ).thenAnswer((_) => old.future);
      cubit.attachOwner(Object(), 'first', 1, () => true);
      await cubit.load();
      final first = cubit.decide(a, approve: true, passcode: '1234');
      when(
        () => repo.list(page: 1, pageSize: 20, filter: null),
      ).thenAnswer((_) async => page([b]));
      when(
        () => repo.decide(id: 'b', approve: true, passcode: '1234'),
      ).thenAnswer((_) => fresh.future);
      cubit.attachOwner(Object(), 'second', 2, () => true);
      await cubit.load();
      final second = cubit.decide(b, approve: true, passcode: '1234');
      old.complete(a.copyWith(status: ApprovalStatus.approved));
      expect(await first, false);
      expect(await cubit.decide(b, approve: true, passcode: '1234'), false);
      fresh.complete(b.copyWith(status: ApprovalStatus.approved));
      expect(await second, true);
      expect((cubit.state as ApprovalCenterLoaded).items.single.id, 'b');
    },
  );
  test(
    'detail keeps pending until confirmed and rejects duplicate decisions',
    () async {
      final cubit = ApprovalDetailCubit(repo, log);
      addTearDown(cubit.close);
      final gate = Completer<ApprovalItem>();
      when(
        () => repo.get('approval_1'),
      ).thenAnswer((_) async => sampleApproval());
      when(
        () => repo.decide(id: 'approval_1', approve: true, passcode: '1234'),
      ).thenAnswer((_) => gate.future);
      await cubit.load('approval_1');
      final pending = cubit.decide(approve: true, passcode: '1234');
      expect(
        (cubit.state as ApprovalDetailLoaded).item.status,
        ApprovalStatus.pending,
      );
      expect(await cubit.decide(approve: false, passcode: '1234'), false);
      gate.complete(sampleApproval(status: ApprovalStatus.approved));
      expect(await pending, true);
      verify(
        () => repo.decide(id: 'approval_1', approve: true, passcode: '1234'),
      ).called(1);
    },
  );
  test(
    'detail disposal discards a delayed result without emitting into a closed cubit',
    () async {
      final cubit = ApprovalDetailCubit(repo, log);
      final gate = Completer<ApprovalItem>();
      when(() => repo.get('approval_1')).thenAnswer((_) => gate.future);
      final pending = cubit.load('approval_1');
      await cubit.close();
      gate.complete(sampleApproval());
      await expectLater(pending, completes);
    },
  );
  for (final field in ['amount', 'currency', 'status', 'frequency']) {
    test('malformed $field never becomes an actionable default', () {
      final body = approvalJson();
      if (field == 'status') {
        body['status'] = 'UNKNOWN';
      } else {
        (body['transaction'] as Map<String, dynamic>)[field] = field == 'amount'
            ? null
            : field == 'currency'
            ? ''
            : 'WEEKLY';
      }
      expect(() => ApprovalItem.fromJson(body), throwsFormatException);
    });
  }
  test('card reference and retry-window metadata survive parsing', () {
    final body = approvalJson();
    (body['card'] as Map<String, dynamic>)['id'] = 'card-fixture';
    body['approvalExpiresAt'] = '2027-01-01T10:05:00Z';
    final item = ApprovalItem.fromJson(body);
    expect(item.cardId, 'card-fixture');
    expect(item.approvalExpiresAt, DateTime.utc(2027, 1, 1, 10, 5));
  });
  test('annual estimate preserves cents beyond floating point precision', () {
    expect(
      sampleApproval(
        frequency: ApprovalFrequency.monthly,
        amount: '9999999999999.99',
      ).recurringEstimate,
      'Estimated annual cost: ₦119,999,999,999,999.88/yr',
    );
  });
  test(
    'a decision recorded elsewhere is shown without claiming a new approval',
    () async {
      final cubit = ApprovalDetailCubit(repo, log);
      addTearDown(cubit.close);
      when(
        () => repo.get('approval_1'),
      ).thenAnswer((_) async => sampleApproval());
      when(
        () => repo.decide(id: 'approval_1', approve: true, passcode: '1234'),
      ).thenThrow(
        ApprovalAlreadyDecided(sampleApproval(status: ApprovalStatus.declined)),
      );
      await cubit.load('approval_1');
      expect(await cubit.decide(approve: true, passcode: '1234'), false);
      final state = cubit.state as ApprovalDetailLoaded;
      expect(state.item.status, ApprovalStatus.declined);
      expect(state.error, contains('already decided'));
      expect(await cubit.decide(approve: true, passcode: '1234'), false);
      verify(
        () => repo.decide(id: 'approval_1', approve: true, passcode: '1234'),
      ).called(1);
    },
  );

  Future<ApprovalDetailCubit> mountDetail(
    WidgetTester t,
    GlobalKey<NavigatorState> nav,
  ) async {
    setDesignSize(t);
    final cubit = ApprovalDetailCubit(repo, log);
    addTearDown(cubit.close);
    when(
      () => repo.get('approval_1'),
    ).thenAnswer((_) async => sampleApproval());
    await t.pumpWidget(
      MaterialApp(
        navigatorKey: nav,
        scaffoldMessengerKey: AppGlobals.scaffoldMessengerKey,
        theme: BondeTheme.dark(),
        builder: (_, child) => BlocProvider<SessionCubit>.value(
          value: session.cubit,
          child: child!,
        ),
        home: ApprovalDetailScreen(approvalId: 'approval_1', cubit: cubit),
      ),
    );
    await t.pumpAndSettle();
    return cubit;
  }

  for (final interruption in [
    'cover',
    'cover-return',
    'background',
    'same-account-login',
    'new-account',
    'dispose',
  ]) {
    testWidgets('late validation cannot decide after $interruption', (t) async {
      final nav = GlobalKey<NavigatorState>();
      await mountDetail(t, nav);
      await t.ensureVisible(find.text('Approve Request'));
      await t.pumpAndSettle();
      await t.tap(find.text('Approve Request'));
      await t.pumpAndSettle();
      final auth = t.widget<EnterPasscodeScreen>(
        find.byType(EnterPasscodeScreen),
      );
      expect(auth.allowBiometrics, false);
      if (interruption.startsWith('cover')) {
        unawaited(
          nav.currentState!.push(
            MaterialPageRoute<void>(
              builder: (_) => const Scaffold(body: Text('COVER')),
            ),
          ),
        );
        await t.pumpAndSettle();
        if (interruption == 'cover-return') {
          nav.currentState!.pop();
          await t.pumpAndSettle();
        }
      }
      if (interruption == 'background') {
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await t.pump();
      }
      if (interruption == 'same-account-login') {
        session.replace(id: 'approval-owner');
      }
      if (interruption == 'new-account') session.replace(id: 'other');
      if (interruption == 'dispose') await t.pumpWidget(const SizedBox());
      auth.onValidated?.call('1234');
      await t.pumpAndSettle();
      verifyNever(
        () => repo.decide(
          id: any(named: 'id'),
          approve: any(named: 'approve'),
          passcode: any(named: 'passcode'),
        ),
      );
      if (interruption == 'cover') expect(find.text('COVER'), findsOneWidget);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    });
  }
  testWidgets(
    'duplicate validation records one decision and cancellation permits a fresh intent',
    (t) async {
      final nav = GlobalKey<NavigatorState>();
      await mountDetail(t, nav);
      when(
        () => repo.decide(id: 'approval_1', approve: true, passcode: '1234'),
      ).thenAnswer(
        (_) async => sampleApproval(status: ApprovalStatus.approved),
      );
      await t.ensureVisible(find.text('Approve Request'));
      await t.pumpAndSettle();
      await t.tap(find.text('Approve Request'));
      await t.pumpAndSettle();
      nav.currentState!.pop();
      await t.pumpAndSettle();
      verifyNever(
        () => repo.decide(
          id: any(named: 'id'),
          approve: any(named: 'approve'),
          passcode: any(named: 'passcode'),
        ),
      );
      await t.tap(find.text('Approve Request'));
      await t.pumpAndSettle();
      final auth = t.widget<EnterPasscodeScreen>(
        find.byType(EnterPasscodeScreen),
      );
      auth.onValidated?.call('1234');
      auth.onValidated?.call('1234');
      await t.pumpAndSettle();
      verify(
        () => repo.decide(id: 'approval_1', approve: true, passcode: '1234'),
      ).called(1);
      expect(find.text('APPROVED'), findsOneWidget);
    },
  );
  testWidgets('returning from detail refreshes the original Pending filter', (
    t,
  ) async {
    setDesignSize(t);
    var current = sampleApproval();
    when(
      () => repo.list(page: 1, pageSize: 20, filter: any(named: 'filter')),
    ).thenAnswer(
      (call) async => page(
        call.namedArguments[#filter] == 'status:PENDING' &&
                current.status != ApprovalStatus.pending
            ? []
            : [current],
      ),
    );
    when(() => repo.get('approval_1')).thenAnswer((_) async => current);
    when(
      () => repo.decide(id: 'approval_1', approve: true, passcode: '1234'),
    ).thenAnswer(
      (_) async => current = current.copyWith(status: ApprovalStatus.approved),
    );
    final list = ApprovalCenterCubit(repo, log),
        detail = ApprovalDetailCubit(repo, log);
    addTearDown(list.close);
    addTearDown(detail.close);
    final router = GoRouter(
      initialLocation: AppRoutes.approvals,
      routes: [
        GoRoute(
          path: AppRoutes.approvals,
          builder: (_, _) => ApprovalCenterScreen(cubit: list),
        ),
        GoRoute(
          path: AppRoutes.approvalDetail,
          builder: (_, _) =>
              ApprovalDetailScreen(approvalId: 'approval_1', cubit: detail),
        ),
      ],
    );
    addTearDown(router.dispose);
    await t.pumpWidget(
      MaterialApp.router(
        routerConfig: router,
        theme: BondeTheme.dark(),
        builder: (_, child) => BlocProvider<SessionCubit>.value(
          value: session.cubit,
          child: child!,
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('Pending'));
    await t.pumpAndSettle();
    await t.tap(find.text('Google Play'));
    await t.pumpAndSettle();
    expect(await detail.decide(approve: true, passcode: '1234'), true);
    router.pop();
    await t.pumpAndSettle();
    expect(list.filter, 'status:PENDING');
    expect((list.state as ApprovalCenterLoaded).items, isEmpty);
  });
  testWidgets(
    'card-rules handoff uses the supplied card and refreshes without deciding',
    (t) async {
      setDesignSize(t);
      when(
        () => repo.get('approval_1'),
      ).thenAnswer((_) async => sampleApproval(cardId: 'owned-card'));
      final detail = ApprovalDetailCubit(repo, log);
      addTearDown(detail.close);
      final router = GoRouter(
        initialLocation: AppRoutes.approvalDetail.withArg('approval_1'),
        routes: [
          GoRoute(
            path: AppRoutes.approvalDetail,
            builder: (_, _) =>
                ApprovalDetailScreen(approvalId: 'approval_1', cubit: detail),
          ),
          GoRoute(
            path: AppRoutes.editCardRules,
            builder: (context, state) => Scaffold(
              body: TextButton(
                onPressed: () => context.pop(),
                child: Text('RULES ${state.pathParameters['id']}'),
              ),
            ),
          ),
        ],
      );
      addTearDown(router.dispose);
      await t.pumpWidget(
        MaterialApp.router(
          routerConfig: router,
          theme: BondeTheme.dark(),
          builder: (_, child) => BlocProvider<SessionCubit>.value(
            value: session.cubit,
            child: child!,
          ),
        ),
      );
      await t.pumpAndSettle();
      await t.ensureVisible(find.text('Review card rules'));
      await t.pumpAndSettle();
      await t.tap(find.text('Review card rules'));
      await t.pumpAndSettle();
      await t.ensureVisible(find.text('Continue to card rules'));
      await t.pumpAndSettle();
      await t.tap(find.text('Continue to card rules'));
      await t.pumpAndSettle();
      expect(find.text('RULES owned-card'), findsOneWidget);
      await t.tap(find.text('RULES owned-card'));
      await t.pumpAndSettle();
      verify(() => repo.get('approval_1')).called(2);
      verifyNever(
        () => repo.decide(
          id: any(named: 'id'),
          approve: any(named: 'approve'),
          passcode: any(named: 'passcode'),
        ),
      );
    },
  );
}
