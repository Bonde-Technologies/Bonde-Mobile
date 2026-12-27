import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/wallet/data/wallet_insights.dart';
import 'package:bonde/features/wallet/data/wallet_repository.dart';
import 'package:bonde/features/wallet/presentation/wallet_analytics_screen.dart';
import 'package:bonde/features/wallet/presentation/wallet_budget_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/asset_mock.dart';
import '../../helpers/finance_owner_fixture.dart';
import '../../helpers/viewport.dart';

class Repo extends Mock implements WalletRepository {}

WalletBudget sampleBudget({String limit = '5000.00'}) => WalletBudget.fromJson({
  'currency': 'NGN',
  'monthlyBudget': limit,
  'spent': '1200.25',
  'resetAt': '2026-11-01T00:00:00Z',
  'daysRemaining': 18,
  'allocations': [
    {
      'id': 'card-1',
      'cardName': 'Project Alpha',
      'last4': '4242',
      'monthlyLimit': '400.00',
      'spent': '280.00',
      'lockTypes': ['BUDGET'],
    },
  ],
});
WalletActivity activity(String id, String date, {String? category}) =>
    WalletActivity.fromJson({
      'id': id,
      'type': 'PAYMENT',
      'status': 'SUCCESS',
      'approvalStatus': 'APPROVED',
      'amount': '50.00',
      'currency': 'NGN',
      'createdAt': date,
      'description': 'Store $id',
      'metadata': {'walletCategory': ?category},
    });
void main() {
  WidgetController.hitTestWarningShouldBeFatal = true;
  late Repo repo;
  setUp(() {
    repo = Repo();
    getIt.registerSingleton<UiFeedbackService>(UiFeedbackService());
    when(() => repo.budget()).thenAnswer((_) async => sampleBudget());
  });
  tearDown(() async {
    await getIt.reset();
  });
  Future<void> pump(WidgetTester tester, Widget screen) async {
    setDesignViewport(tester);
    mockImageAssets(tester);
    await tester.pumpWidget(
      MaterialApp(
        builder: (_, child) => ownedFinance(child!),
        theme: BondeTheme.dark(),
        scaffoldMessengerKey: AppGlobals.scaffoldMessengerKey,
        home: screen,
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('budget overview opens real allocation details', (tester) async {
    await pump(tester, WalletBudgetScreen(repository: repo));
    expect(find.text('18 days remaining'), findsOneWidget);
    expect(find.text('Project Alpha'), findsOneWidget);
    await safeTap(tester, find.text('Project Alpha'));
    await tester.pumpAndSettle();
    expect(find.text('Budget Allocation'), findsOneWidget);
    expect(find.text('₦120.00'), findsOneWidget);
  });
  testWidgets(
    'monthly budget editor saves through API before showing success',
    (tester) async {
      when(
        () => repo.updateBudget('5000.00'),
      ).thenAnswer((_) async => sampleBudget());
      await pump(
        tester,
        EditWalletBudgetScreen(repository: repo, budget: sampleBudget()),
      );
      await safeTap(tester, find.text('Continue'));
      await tester.pumpAndSettle();
      expect(find.text('Budget Updated'), findsOneWidget);
      verify(() => repo.updateBudget('5000.00')).called(1);
    },
  );
  testWidgets(
    'budget save errors use global feedback and do not show success',
    (tester) async {
      when(() => repo.updateBudget('5000.00')).thenThrow(
        const ApiFailure(
          kind: FailureKind.network,
          message: 'Could not save budget',
        ),
      );
      await pump(
        tester,
        EditWalletBudgetScreen(repository: repo, budget: sampleBudget()),
      );
      await safeTap(tester, find.text('Continue'));
      await tester.pumpAndSettle();
      expect(find.text('Could not save budget'), findsOneWidget);
      expect(find.text('Budget Updated'), findsNothing);
    },
  );
  testWidgets('analytics switches calendar periods and filters real activity', (
    tester,
  ) async {
    when(() => repo.activity()).thenAnswer(
      (_) async => [
        activity('week', '2026-10-13T12:00:00Z'),
        activity('month', '2026-10-01T12:00:00Z'),
        activity('year', '2026-01-01T12:00:00Z'),
      ],
    );
    await pump(
      tester,
      WalletAnalyticsScreen(
        repository: repo,
        currency: 'NGN',
        now: DateTime(2026, 10, 14),
      ),
    );
    expect(find.text('Store week'), findsOneWidget);
    expect(find.text('Store month'), findsNothing);
    await safeTap(tester, find.text('Month'));
    await tester.pumpAndSettle();
    expect(find.text('Store month'), findsOneWidget);
    expect(find.text('Store year'), findsNothing);
    await safeTap(tester, find.text('Year'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Store year'),
      120,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Store year'), findsOneWidget);
  });
  testWidgets('categorization selects a searched category and persists it', (
    tester,
  ) async {
    var categorized = false;
    when(() => repo.activity()).thenAnswer(
      (_) async => [
        activity(
          '1',
          '2026-10-13T12:00:00Z',
          category: categorized ? 'TRAVEL' : null,
        ),
      ],
    );
    when(() => repo.categorize('1', SpendingCategory.travel)).thenAnswer((
      _,
    ) async {
      categorized = true;
    });
    await pump(
      tester,
      WalletAnalyticsScreen(
        repository: repo,
        currency: 'NGN',
        now: DateTime(2026, 10, 14),
      ),
    );
    await safeTap(tester, find.text('Categories'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Categorize'),
      180,
      scrollable: find.byType(Scrollable).first,
    );
    await safeTap(tester, find.text('Categorize'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'travel');
    await tester.pumpAndSettle();
    expect(find.text('Groceries'), findsNothing);
    await safeTap(tester, find.text('Travel'));
    await tester.pump();
    await safeTap(tester, find.text('Done'));
    await tester.pumpAndSettle();
    verify(() => repo.categorize('1', SpendingCategory.travel)).called(1);
    expect(find.text('0 Action Required'), findsOneWidget);
  });
  testWidgets(
    'new monthly budget uses an editable amount and preserves cents',
    (tester) async {
      when(
        () => repo.updateBudget('1520.25'),
      ).thenAnswer((_) async => sampleBudget(limit: '1520.25'));
      await pump(
        tester,
        EditWalletBudgetScreen(repository: repo, budget: sampleBudget()),
      );
      await tester.enterText(
        find.byKey(const ValueKey('new-monthly-budget')),
        '1520.25',
      );
      await safeTap(tester, find.text('Continue'));
      await tester.pumpAndSettle();
      verify(() => repo.updateBudget('1520.25')).called(1);
      expect(find.text('Budget Updated'), findsOneWidget);
    },
  );

  testWidgets(
    'clearing a new monthly budget disables Continue without an error',
    (tester) async {
      await pump(
        tester,
        EditWalletBudgetScreen(repository: repo, budget: sampleBudget()),
      );
      await tester.enterText(
        find.byKey(const ValueKey('new-monthly-budget')),
        '',
      );
      await tester.pump();
      final button = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Continue'),
      );
      expect(button.onPressed, isNull);
      expect(tester.takeException(), isNull);
    },
  );

  for (final viewport in kConstrainedViewports) {
    testWidgets('budget editor fits ${viewport.label}', (tester) async {
      setViewport(tester, viewport.size);
      mockImageAssets(tester);
      await tester.pumpWidget(
        MaterialApp(
          builder: (_, child) => ownedFinance(child!),
          theme: BondeTheme.dark(),
          home: EditWalletBudgetScreen(
            repository: repo,
            budget: sampleBudget(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}

Future<void> safeTap(WidgetTester tester, Finder target) async {
  if (target.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      target,
      120,
      scrollable: find.byType(Scrollable).first,
    );
  }
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
}
