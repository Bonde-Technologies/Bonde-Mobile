import 'dart:async';

import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/network/paginated_response.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/widgets/skeleton.dart';
import 'package:bonde/features/transactions/data/transaction_record.dart';
import 'package:bonde/features/transactions/data/transactions_repository.dart';
import 'package:bonde/features/transactions/presentation/receipt_exporter.dart';
import 'package:bonde/features/transactions/presentation/transaction_detail_screen.dart';
import 'package:bonde/features/transactions/presentation/transaction_receipt_screen.dart';
import 'package:bonde/features/transactions/presentation/transactions_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/asset_mock.dart';
import '../../helpers/finance_owner_fixture.dart';
import '../../helpers/viewport.dart';
import 'transaction_design_samples.dart';
import 'transaction_samples.dart';

class _Repo extends Mock implements TransactionsRepository {}

class _Exporter extends ReceiptExporter {
  Uint8List? bytes;
  bool? pdf;
  String? id;
  @override
  Future<void> share(
    Uint8List png, {
    required String id,
    required bool pdf,
    required Rect origin,
  }) async {
    bytes = png;
    this.id = id;
    this.pdf = pdf;
  }
}

PaginatedResponse<TransactionRecord> page(
  List<TransactionRecord> items, {
  int number = 1,
  int pages = 1,
}) => PaginatedResponse(
  items: items,
  total: 21,
  page: number,
  pageSize: 20,
  totalPages: pages,
);
void main() {
  late _Repo repo;
  setUp(() {
    repo = _Repo();
    GetIt.instance.registerSingleton<UiFeedbackService>(UiFeedbackService());
    addTearDown(GetIt.instance.reset);
  });
  Future<void> pump(
    WidgetTester tester,
    Widget child, {
    bool constrained = false,
    Size? viewport,
  }) async {
    if (viewport != null) {
      setViewport(tester, viewport);
      setTextScale(tester, 1.6);
    } else if (constrained) {
      setConstrainedViewport(tester);
    } else {
      setDesignViewport(tester);
    }
    mockImageAssets(tester);
    await tester.pumpWidget(
      ownedFinance(
        MaterialApp(
          theme: BondeTheme.dark(),
          scaffoldMessengerKey: AppGlobals.scaffoldMessengerKey,
          home: child,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('search and effective status filters include subsequent pages', (
    tester,
  ) async {
    when(() => repo.list()).thenAnswer(
      (_) async => page([transaction(description: 'First purchase')], pages: 2),
    );
    when(() => repo.list(page: 2)).thenAnswer(
      (_) async => page(
        [
          transaction(
            id: 'second',
            approval: 'PENDING',
            description: 'Second purchase',
          ),
        ],
        number: 2,
        pages: 2,
      ),
    );
    await pump(tester, TransactionsScreen(repository: repo));
    await tester.enterText(find.byType(TextField), 'Second');
    await tester.pumpAndSettle();
    expect(find.text('Second purchase'), findsOneWidget);
    expect(find.text('First purchase'), findsNothing);
    await tester.tap(find.byTooltip('Filter transactions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Completed'));
    await tester.ensureVisible(find.text('Apply Filter'));
    await tester.tap(find.text('Apply Filter'));
    await tester.pumpAndSettle();
    expect(find.text('No matching transactions'), findsOneWidget);
    await tester.tap(find.byTooltip('Filter transactions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pending').last);
    await tester.ensureVisible(find.text('Apply Filter'));
    await tester.tap(find.text('Apply Filter'));
    await tester.pumpAndSettle();
    expect(find.text('Second purchase'), findsOneWidget);
    verify(() => repo.list(page: 2)).called(1);
  });
  testWidgets('initial errors retry and empty histories are explicit', (
    tester,
  ) async {
    when(() => repo.list()).thenThrow(
      const ApiFailure(kind: FailureKind.network, message: 'Offline'),
    );
    await pump(tester, TransactionsScreen(repository: repo));
    expect(find.text('Offline'), findsOneWidget);
    when(() => repo.list()).thenAnswer((_) async => page([]));
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('No transactions yet'), findsOneWidget);
  });
  testWidgets(
    'detail to receipt preserves selected identity and back navigation',
    (tester) async {
      when(() => repo.get('chosen-id')).thenAnswer(
        (_) async => TransactionRecord.fromJson({
          ...transactionJson(id: 'chosen-id'),
          'amount': '75.00',
          'currency': 'USD',
        }),
      );
      setDesignViewport(tester);
      mockImageAssets(tester);
      final router = GoRouter(
        initialLocation: '/details/chosen-id',
        routes: [
          GoRoute(
            path: '/details/:id',
            builder: (_, state) => TransactionDetailScreen(
              transactionId: state.pathParameters['id']!,
              repository: repo,
            ),
          ),
          GoRoute(
            path: '/app/transactions/:id/receipt',
            builder: (_, state) => TransactionReceiptScreen(
              transactionId: state.pathParameters['id']!,
              repository: repo,
            ),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ownedFinance(
          MaterialApp.router(theme: BondeTheme.dark(), routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('View Receipt'));
      await tester.tap(find.text('View Receipt'));
      await tester.pumpAndSettle();
      expect(find.text('Transaction Receipt'), findsOneWidget);
      expect(find.text('chosen-id'), findsOneWidget);
      expect(find.text('\$75.00'), findsNWidgets(2));
      expect(find.text('₦35,000.00'), findsNothing);
      router.pop();
      await tester.pumpAndSettle();
      expect(find.text('Transaction Details'), findsOneWidget);
    },
  );
  testWidgets('copy action sends the selected ID to the clipboard', (
    tester,
  ) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    when(
      () => repo.get('chosen-id'),
    ).thenAnswer((_) async => transaction(id: 'chosen-id'));
    await pump(
      tester,
      TransactionDetailScreen(transactionId: 'chosen-id', repository: repo),
    );
    await tester.ensureVisible(find.byTooltip('Copy transaction id'));
    await tester.tap(find.byTooltip('Copy transaction id'));
    await tester.pumpAndSettle();
    expect(copied, 'chosen-id');
  });
  testWidgets('receipt shares real PNG and PDF bytes without sample content', (
    tester,
  ) async {
    final exporter = _Exporter();
    when(
      () => repo.get('chosen-id'),
    ).thenAnswer((_) async => transaction(id: 'chosen-id', status: 'PENDING'));
    await pump(
      tester,
      TransactionReceiptScreen(
        transactionId: 'chosen-id',
        repository: repo,
        exporter: exporter,
      ),
    );
    expect(find.text('Transaction pending'), findsOneWidget);
    expect(find.text('Total debited'), findsNothing);
    await tester.ensureVisible(find.text('Share image'));
    await tester.tap(find.text('Share image'));
    await tester.pump();
    // Native image encoding completes outside the fake clock. Alternate real
    // work and frames until capture completes, rather than assuming 100ms.
    Future<void> waitForExport(bool pdf) async {
      for (var i = 0; i < 200 && exporter.pdf != pdf; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(exporter.pdf, pdf);
    }

    await waitForExport(false);
    await tester.pumpAndSettle();
    expect(exporter.bytes, isNotNull);
    expect(exporter.bytes!.take(4), [137, 80, 78, 71]);
    expect(exporter.id, 'chosen-id');
    expect(exporter.pdf, false);
    final pdf = await tester.runAsync(
      () => ReceiptExporter().createPdf(exporter.bytes!),
    );
    expect(String.fromCharCodes(pdf!.take(5)), '%PDF-');
    await tester.tap(find.text('Share PDF'));
    await tester.pump();
    await waitForExport(true);
    await tester.pumpAndSettle();
    expect(exporter.pdf, true);
  });
  for (final receipt in [false, true]) {
    testWidgets(
      '${receipt ? 'receipt' : 'detail'} wraps long metadata at accessible sizes',
      (tester) async {
        when(() => repo.get('long-id')).thenAnswer(
          (_) async => TransactionRecord.fromJson(
            transactionJson(
              id: 'very-long-transaction-identifier-with-no-breaks-123456',
              metadata: {
                'transactionType': 'PREMIUM_SUBSCRIPTION',
                'plan': 'A premium plan with a very long display name',
                'billingFrequency': 'Monthly',
              },
            ),
          ),
        );
        await pump(
          tester,
          receipt
              ? TransactionReceiptScreen(
                  transactionId: 'long-id',
                  repository: repo,
                )
              : TransactionDetailScreen(
                  transactionId: 'long-id',
                  repository: repo,
                ),
          constrained: true,
        );
        await tester.drag(
          find.byType(SingleChildScrollView).first,
          const Offset(0, -800),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  }
  for (final screen in ['list', 'detail', 'receipt']) {
    testWidgets(
      '$screen pulls fresh server data and remains refreshable after an error',
      (tester) async {
        var requests = 0;
        Future<TransactionRecord> nextRecord() async {
          requests++;
          if (requests == 2) {
            throw const ApiFailure(
              kind: FailureKind.network,
              message: 'Refresh unavailable',
            );
          }
          return transaction(
            description: requests == 1 ? 'Before refresh' : 'After refresh',
          );
        }

        when(() => repo.get('transaction-1')).thenAnswer((_) => nextRecord());
        when(
          () => repo.list(),
        ).thenAnswer((_) async => page([await nextRecord()]));
        await pump(tester, switch (screen) {
          'list' => TransactionsScreen(repository: repo),
          'detail' => TransactionDetailScreen(
            transactionId: 'transaction-1',
            repository: repo,
          ),
          _ => TransactionReceiptScreen(
            transactionId: 'transaction-1',
            repository: repo,
          ),
        });
        expect(find.text('Before refresh'), findsWidgets);
        await tester.drag(find.byType(RefreshIndicator), const Offset(0, 500));
        await tester.pumpAndSettle();
        expect(find.text('Refresh unavailable'), findsOneWidget);
        await tester.drag(find.byType(RefreshIndicator), const Offset(0, 500));
        await tester.pumpAndSettle();
        expect(find.text('After refresh'), findsWidgets);
        expect(requests, 3);
        expect(tester.takeException(), isNull);
      },
    );
  }
  testWidgets('empty history remains pull-to-refreshable', (tester) async {
    var requests = 0;
    when(
      () => repo.list(),
    ).thenAnswer((_) async => page(++requests == 1 ? [] : [transaction()]));
    await pump(tester, TransactionsScreen(repository: repo));
    expect(find.text('Make a transfer'), findsOneWidget);
    await tester.drag(find.byType(RefreshIndicator), const Offset(0, 500));
    await tester.pumpAndSettle();
    expect(find.text('Selected purchase'), findsOneWidget);
    expect(requests, 2);
  });

  for (final viewport in [const Size(640, 360), const Size(1024, 1366)]) {
    for (final screen in ['list', 'detail', 'receipt']) {
      testWidgets('$screen fits $viewport with large system text', (
        tester,
      ) async {
        when(() => repo.list()).thenAnswer((_) async => page([transaction()]));
        when(
          () => repo.get('transaction-1'),
        ).thenAnswer((_) async => transaction());
        await pump(tester, switch (screen) {
          'list' => TransactionsScreen(repository: repo),
          'detail' => TransactionDetailScreen(
            transactionId: 'transaction-1',
            repository: repo,
          ),
          _ => TransactionReceiptScreen(
            transactionId: 'transaction-1',
            repository: repo,
          ),
        }, viewport: viewport);
        await tester.drag(find.byType(RefreshIndicator), const Offset(0, -600));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  }
  for (final screen in ['list', 'detail', 'receipt']) {
    testWidgets('$screen loads with existing skeleton widgets and no logo', (
      tester,
    ) async {
      final pending = Completer<TransactionRecord>();
      when(() => repo.get('transaction-1')).thenAnswer((_) => pending.future);
      when(
        () => repo.list(),
      ).thenAnswer((_) async => page([await pending.future]));
      setConstrainedViewport(tester);
      mockImageAssets(tester);
      await tester.pumpWidget(
        ownedFinance(
          MaterialApp(
            theme: BondeTheme.dark(),
            home: switch (screen) {
              'list' => TransactionsScreen(repository: repo),
              'detail' => TransactionDetailScreen(
                transactionId: 'transaction-1',
                repository: repo,
              ),
              _ => TransactionReceiptScreen(
                transactionId: 'transaction-1',
                repository: repo,
              ),
            },
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byType(SkeletonBox), findsWidgets);
      expect(
        find.image(const AssetImage('assets/icons/app_icon.png')),
        findsNothing,
      );
      expect(find.byType(RefreshIndicator), findsOneWidget);
      expect(tester.takeException(), isNull);
      pending.complete(transaction());
      await tester.pumpAndSettle();
      expect(find.byType(SkeletonBox), findsNothing);
    });
  }
  for (final kind in designKinds) {
    testWidgets(
      '$kind matches its reference section and keeps receipt navigation',
      (tester) async {
        final record = designTransaction(kind);
        when(() => repo.get(record.id)).thenAnswer((_) async => record);
        await pump(
          tester,
          TransactionDetailScreen(transactionId: record.id, repository: repo),
        );
        expect(find.text(record.title), findsWidgets);
        expect(find.text(record.subtitle), findsWidgets);
        expect(find.text('Transaction activity'), findsOneWidget);
        expect(find.text('View Receipt'), findsOneWidget);
        expect(find.text(record.reference), findsOneWidget);
        if (record.card != null) {
          expect(find.text('Card used'), findsOneWidget);
          expect(find.text(record.card!.status!), findsOneWidget);
        }
        expect(tester.takeException(), isNull);
      },
    );
  }
  for (final kind in [
    'ONE_TIME_PURCHASE',
    'PREMIUM_SUBSCRIPTION',
    'SUBSCRIPTION_RENEWAL',
  ]) {
    testWidgets('$kind includes its linked card panel', (tester) async {
      final record = TransactionRecord.fromJson(
        transactionJson(
          metadata: {
            'transactionType': kind,
            'card': {
              'name': 'Subscription Card',
              'last4': '4821',
              'type': 'Merchant-Locked',
              'origin': 'Existing card',
              'status': 'Active',
            },
          },
        ),
      );
      when(() => repo.get(record.id)).thenAnswer((_) async => record);
      await pump(
        tester,
        TransactionDetailScreen(transactionId: record.id, repository: repo),
      );
      expect(find.byType(TransactionCardPanel), findsOneWidget);
      expect(find.text('Subscription Card'), findsOneWidget);
      expect(find.text('Card used'), findsOneWidget);
      expect(find.text('Merchant-Locked'), findsOneWidget);
      expect(find.text('Existing card'), findsOneWidget);
      expect(find.text('Active'), findsOneWidget);
    });
  }
}
