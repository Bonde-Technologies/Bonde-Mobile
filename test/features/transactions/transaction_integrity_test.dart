import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/network/paginated_response.dart';
import 'package:bonde/core/services/profile_preferences.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/widgets/bonde_button.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/transactions/data/transaction_filter.dart';
import 'package:bonde/features/transactions/data/transaction_record.dart';
import 'package:bonde/features/transactions/data/transactions_repository.dart';
import 'package:bonde/features/transactions/presentation/receipt_exporter.dart';
import 'package:bonde/features/transactions/presentation/transaction_detail_screen.dart';
import 'package:bonde/features/transactions/presentation/transaction_receipt_screen.dart';
import 'package:bonde/features/transactions/presentation/transactions_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/asset_mock.dart';
import '../../helpers/passcode_entry_fakes.dart';
import '../../helpers/viewport.dart';
import 'transaction_samples.dart';

class Repo extends Mock implements TransactionsRepository {}

class DeferredPdf extends ReceiptExporter {
  final entered = Completer<void>();
  final result = Completer<Uint8List>();
  @override
  Future<Uint8List> createPdf(Uint8List png) {
    entered.complete();
    return result.future;
  }
}

class PendingExports extends ReceiptExporter {
  final ids = <String>[];
  final gates = <Completer<void>>[];
  @override
  Future<void> share(
    Uint8List png, {
    required String id,
    required bool pdf,
    required ui.Rect origin,
  }) {
    ids.add(id);
    final gate = Completer<void>();
    gates.add(gate);
    return gate.future;
  }
}

PaginatedResponse<TransactionRecord> page(
  List<TransactionRecord> rows, {
  int number = 1,
  int pages = 1,
}) => PaginatedResponse(
  items: rows,
  total: rows.length,
  page: number,
  pageSize: 20,
  totalPages: pages,
);
void main() {
  late Repo repo;
  late EntrySession session;
  setUp(() {
    repo = Repo();
    session = EntrySession(unlocked: true);
    ProfilePreferences.instance.value = {};
    GetIt.I.registerSingleton<UiFeedbackService>(UiFeedbackService());
  });
  tearDown(() async {
    await session.close();
    ProfilePreferences.instance.value = {};
    await GetIt.I.reset();
  });
  Future<void> mount(WidgetTester t, Widget child) async {
    setDesignViewport(t);
    mockImageAssets(t);
    await t.pumpWidget(
      BlocProvider<SessionCubit>.value(
        value: session.cubit,
        child: MaterialApp(
          theme: BondeTheme.dark(),
          scaffoldMessengerKey: AppGlobals.scaffoldMessengerKey,
          home: child,
        ),
      ),
    );
    await t.pump(const Duration(milliseconds: 1500));
  }

  test('calendar filter uses the day displayed in the profile timezone', () {
    ProfilePreferences.instance.value = {'timeZone': 'Africa/Lagos'};
    final item = TransactionRecord.fromJson({
      ...transactionJson(),
      'createdAt': '2026-10-16T23:30:00Z',
    });
    expect(
      TransactionFilter(
        startDate: DateTime(2026, 10, 17),
        endDate: DateTime(2026, 10, 17),
      ).matches(item),
      isTrue,
    );
    expect(
      TransactionFilter(endDate: DateTime(2026, 10, 16)).matches(item),
      isFalse,
    );
  });
  test('failed filter includes declined without treating it as completed', () {
    final item = TransactionRecord.fromJson({
      ...transactionJson(),
      'approvalStatus': 'DECLINED',
    });
    expect(
      const TransactionFilter(
        status: TransactionFilterStatus.failed,
      ).matches(item),
      isTrue,
    );
    expect(
      const TransactionFilter(
        status: TransactionFilterStatus.completed,
      ).matches(item),
      isFalse,
    );
  });
  test(
    'new subscription uses supplied facts without inventing absent dates',
    () {
      final item = TransactionRecord.fromJson({
        ...transactionJson(),
        'metadata': {
          'transactionType': 'NEW_SUBSCRIPTION',
          'service': 'Example service',
          'plan': 'Individual',
          'subscriptionPrice': '10.00',
        },
      });
      expect(item.typeLabel, 'New subscription');
      expect(
        item.details.any((x) => x.label == 'Plan' && x.value == 'Individual'),
        isTrue,
      );
      expect(item.details.any((x) => x.label == 'Next billing date'), isFalse);
    },
  );
  test(
    'retired export cannot open native share after asynchronous PDF preparation',
    () async {
      final exporter = DeferredPdf();
      var active = true;
      final work = withReceiptExportOwner(
        () => active,
        () => exporter.share(
          Uint8List(0),
          id: 'private-record',
          pdf: true,
          origin: const ui.Rect.fromLTWH(0, 0, 300, 800),
        ),
      );
      await exporter.entered.future;
      active = false;
      exporter.result.complete(Uint8List(4));
      await work;
    },
  );
  for (final receipt in [false, true]) {
    testWidgets(
      'late private ${receipt ? 'receipt' : 'detail'} read is hidden on account replacement',
      (t) async {
        final pending = Completer<TransactionRecord>();
        when(() => repo.get('private')).thenAnswer((_) => pending.future);
        await mount(
          t,
          receipt
              ? TransactionReceiptScreen(
                  transactionId: 'private',
                  repository: repo,
                )
              : TransactionDetailScreen(
                  transactionId: 'private',
                  repository: repo,
                ),
        );
        session.replace(id: 'other');
        pending.complete(
          TransactionRecord.fromJson({
            ...transactionJson(id: 'private'),
            'description': 'Private purchase',
          }),
        );
        await t.pumpAndSettle();
        expect(find.text('Private purchase'), findsNothing);
        expect(find.textContaining('session changed'), findsOneWidget);
      },
    );
    testWidgets(
      'mismatched ${receipt ? 'receipt' : 'detail'} response cannot show another record',
      (t) async {
        when(() => repo.get('selected')).thenAnswer(
          (_) async => transaction(id: 'wrong', description: 'Wrong purchase'),
        );
        await mount(
          t,
          receipt
              ? TransactionReceiptScreen(
                  transactionId: 'selected',
                  repository: repo,
                )
              : TransactionDetailScreen(
                  transactionId: 'selected',
                  repository: repo,
                ),
        );
        expect(find.text('Wrong purchase'), findsNothing);
        expect(find.textContaining('Could not load'), findsOneWidget);
      },
    );
    testWidgets(
      'same widget changes record and ignores older response $receipt',
      (t) async {
        final old = Completer<TransactionRecord>();
        when(() => repo.get('old')).thenAnswer((_) => old.future);
        when(() => repo.get('new')).thenAnswer(
          (_) async => transaction(id: 'new', description: 'New purchase'),
        );
        final id = ValueNotifier('old');
        addTearDown(id.dispose);
        await mount(
          t,
          ValueListenableBuilder<String>(
            valueListenable: id,
            builder: (_, value, _) => receipt
                ? TransactionReceiptScreen(
                    transactionId: value,
                    repository: repo,
                  )
                : TransactionDetailScreen(
                    transactionId: value,
                    repository: repo,
                  ),
          ),
        );
        id.value = 'new';
        await t.pumpAndSettle();
        old.complete(transaction(id: 'old', description: 'Old purchase'));
        await t.pumpAndSettle();
        expect(find.text('Old purchase'), findsNothing);
        expect(find.text('New purchase'), findsWidgets);
      },
    );
  }
  testWidgets('feed deduplicates records from adjacent pages', (t) async {
    final item = transaction(description: 'Only once');
    when(() => repo.list()).thenAnswer((_) async => page([item], pages: 2));
    when(
      () => repo.list(page: 2),
    ).thenAnswer((_) async => page([item], number: 2, pages: 2));
    await mount(t, TransactionsScreen(repository: repo));
    expect(find.text('Only once'), findsOneWidget);
  });
  testWidgets('repeated detail taps push one exact record', (t) async {
    when(() => repo.list()).thenAnswer(
      (_) async =>
          page([transaction(id: 'record-42', description: 'Exact purchase')]),
    );
    var visits = 0;
    final router = GoRouter(
      initialLocation: '/feed',
      routes: [
        GoRoute(
          path: '/feed',
          builder: (_, _) => TransactionsScreen(repository: repo),
        ),
        GoRoute(
          path: '/app/transactions/:id',
          builder: (_, state) {
            visits++;
            return Scaffold(
              body: Text('Selected ${state.pathParameters['id']}'),
            );
          },
        ),
      ],
    );
    addTearDown(router.dispose);
    setDesignViewport(t);
    mockImageAssets(t);
    await t.pumpWidget(
      BlocProvider<SessionCubit>.value(
        value: session.cubit,
        child: MaterialApp.router(
          theme: BondeTheme.dark(),
          routerConfig: router,
        ),
      ),
    );
    await t.pumpAndSettle();
    final callback = t
        .widget<InkWell>(
          find
              .ancestor(
                of: find.text('Exact purchase'),
                matching: find.byType(InkWell),
              )
              .first,
        )
        .onTap!;
    callback();
    callback();
    await t.pumpAndSettle();
    expect(find.text('Selected record-42'), findsOneWidget);
    expect(visits, 1);
    router.pop();
    await t.pumpAndSettle();
    expect(router.canPop(), isFalse);
  });
  testWidgets('support confirmation closes once and opens one destination', (
    t,
  ) async {
    when(
      () => repo.get('selected'),
    ).thenAnswer((_) async => transaction(id: 'selected'));
    var visits = 0;
    final router = GoRouter(
      initialLocation: '/receipt',
      routes: [
        GoRoute(
          path: '/receipt',
          builder: (_, _) => TransactionReceiptScreen(
            transactionId: 'selected',
            repository: repo,
          ),
        ),
        GoRoute(
          path: '/app/profile/support',
          builder: (_, _) {
            visits++;
            return const Scaffold(body: Text('Support destination'));
          },
        ),
      ],
    );
    addTearDown(router.dispose);
    setDesignViewport(t);
    mockImageAssets(t);
    await t.pumpWidget(
      BlocProvider<SessionCubit>.value(
        value: session.cubit,
        child: MaterialApp.router(
          theme: BondeTheme.dark(),
          routerConfig: router,
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('Get help'));
    await t.pumpAndSettle();
    await t.tap(find.text('Get help'));
    await t.pumpAndSettle();
    final action = t
        .widget<BondeButton>(
          find.widgetWithText(BondeButton, 'Contact support'),
        )
        .onPressed!;
    action();
    action();
    await t.pumpAndSettle();
    expect(find.text('Support destination'), findsOneWidget);
    expect(visits, 1);
    router.pop();
    await t.pumpAndSettle();
    expect(find.text('Transaction Receipt'), findsOneWidget);
    expect(router.canPop(), isFalse);
  });
  testWidgets(
    'older share completion cannot release the newer record busy latch',
    (t) async {
      final exporter = PendingExports();
      final id = ValueNotifier('old');
      addTearDown(id.dispose);
      for (final value in ['old', 'new']) {
        when(
          () => repo.get(value),
        ).thenAnswer((_) async => transaction(id: value));
      }
      await mount(
        t,
        ValueListenableBuilder<String>(
          valueListenable: id,
          builder: (_, value, _) => TransactionReceiptScreen(
            transactionId: value,
            repository: repo,
            exporter: exporter,
          ),
        ),
      );
      Future<void> start(int count) async {
        await t.ensureVisible(find.text('Share image'));
        await t.pumpAndSettle();
        await t.tap(find.text('Share image'));
        await t.pump();
        for (var i = 0; i < 200 && exporter.ids.length < count; i++) {
          await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 10)),
          );
          await t.pump(const Duration(milliseconds: 16));
        }
        expect(exporter.ids.length, count);
      }

      await start(1);
      id.value = 'new';
      await t.pumpAndSettle();
      await start(2);
      exporter.gates.first.complete();
      await t.pump();
      await t.pump(const Duration(milliseconds: 32));
      expect(
        t
            .widget<BondeButton>(
              find.widgetWithText(BondeButton, 'Share image'),
            )
            .onPressed,
        isNull,
      );
      exporter.gates.last.complete();
      await t.pumpAndSettle();
      expect(
        t
            .widget<BondeButton>(
              find.widgetWithText(BondeButton, 'Share image'),
            )
            .onPressed,
        isNotNull,
      );
    },
  );
}
