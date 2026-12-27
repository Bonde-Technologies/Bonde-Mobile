import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/network/paginated_response.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/cards/data/card_models.dart';
import 'package:bonde/features/cards/data/cards_repository.dart';
import 'package:bonde/features/cards/presentation/card_activity_screen.dart';
import 'package:bonde/features/cards/presentation/card_assets.dart';
import 'package:bonde/features/cards/presentation/widgets/card_history_timeline.dart';
import 'package:bonde/features/cards/presentation/widgets/card_png_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/asset_mock.dart';
import '../../helpers/finance_owner_fixture.dart';
import '../../helpers/set_design_size.dart';
import 'cards_samples.dart';

class _MockRepo extends Mock implements CardsRepository {}

void main() {
  late _MockRepo repo;
  setUp(() {
    repo = _MockRepo();
    GetIt.instance.registerLazySingleton<UiFeedbackService>(
      UiFeedbackService.new,
    );
    addTearDown(GetIt.instance.reset);
  });

  PaginatedResponse<CardTransaction> page(
    List<CardTransaction> items, {
    int number = 1,
    int pages = 1,
  }) => PaginatedResponse(
    items: items,
    total: items.length,
    page: number,
    pageSize: 20,
    totalPages: pages,
  );

  Future<void> pump(WidgetTester tester, {bool history = false}) async {
    setDesignSize(tester);
    mockImageAssets(tester);
    await tester.pumpWidget(
      MaterialApp(
        builder: (_, child) => ownedFinance(child!),
        theme: BondeTheme.dark(),
        scaffoldMessengerKey: AppGlobals.scaffoldMessengerKey,
        home: history
            ? CardActivityScreen.history(cardId: 'card_1', repository: repo)
            : CardActivityScreen.transactions(
                cardId: 'card_1',
                repository: repo,
              ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('search covers transactions beyond the first backend page', (
    tester,
  ) async {
    when(() => repo.transactions('card_1')).thenAnswer(
      (_) async => page([sampleTransaction(description: 'Spotify')], pages: 2),
    );
    when(() => repo.transactions('card_1', page: 2)).thenAnswer(
      (_) async => page(
        [sampleTransaction(id: 'txn_2', description: 'Netflix')],
        number: 2,
        pages: 2,
      ),
    );
    await pump(tester);
    await tester.enterText(find.byType(TextField), 'Netflix');
    await tester.pumpAndSettle();
    expect(find.text('Netflix'), findsNWidgets(2)); // Search input and result.
    expect(find.text('Spotify'), findsNothing);
    verify(() => repo.transactions('card_1', page: 2)).called(1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('embedded filter limits results by transaction status', (
    tester,
  ) async {
    when(() => repo.transactions('card_1')).thenAnswer(
      (_) async => page([
        sampleTransaction(
          description: 'Settled',
          status: CardTransactionStatus.success,
          approvalStatus: CardApprovalStatus.approved,
        ),
        sampleTransaction(
          id: 'txn_2',
          description: 'Rejected',
          status: CardTransactionStatus.fail,
        ),
      ]),
    );
    await pump(tester);
    await tester.tap(find.byTooltip('Filter transactions'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, 'Failed'));
    await tester.pumpAndSettle();
    expect(find.text('Rejected'), findsOneWidget);
    expect(find.text('Settled'), findsNothing);
  });

  testWidgets(
    'history shows real changes and event-specific icons newest first',
    (tester) async {
      when(() => repo.history('card_1')).thenAnswer(
        (_) async => [
          sampleHistory(
            event: 'create',
          ).copyWith(createdAt: DateTime(2026, 10, 1)),
          sampleHistory(
            event: 'resume',
          ).copyWith(createdAt: DateTime(2026, 10, 4)),
          sampleHistory(
            event: 'pause',
          ).copyWith(createdAt: DateTime(2026, 10, 3)),
          sampleHistory(event: 'limit').copyWith(
            createdAt: DateTime(2026, 10, 2),
            changes: {
              'before': {'maxSpendLimit': '50.00'},
              'after': {'maxSpendLimit': '100.00'},
            },
          ),
        ],
      );
      await pump(tester, history: true);
      expect(find.text('Spending ceiling raised ₦50 → ₦100'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Card Resumed')).dy,
        lessThan(tester.getTopLeft(find.text('Card Created')).dy),
      );
      final icons = tester
          .widgetList<CardPngIcon>(find.byType(CardPngIcon))
          .map((icon) => icon.asset);
      expect(
        icons,
        containsAll([
          CardAssets.cardCreated,
          CardAssets.cardResumed,
          CardAssets.cardPaused,
          CardAssets.limitChanged,
        ]),
      );
      final timelineIcons = tester.widgetList<CardPngIcon>(
        find.descendant(
          of: find.byType(CardHistoryTimeline),
          matching: find.byType(CardPngIcon),
        ),
      );
      expect(
        timelineIcons
            .firstWhere((icon) => icon.asset == CardAssets.cardResumed)
            .color,
        Brand.success,
      );
      expect(
        timelineIcons
            .firstWhere((icon) => icon.asset == CardAssets.cardPaused)
            .color,
        Brand.primary,
      );
      expect(
        timelineIcons
            .firstWhere((icon) => icon.asset == CardAssets.cardCreated)
            .color,
        Colors.white,
      );
      expect(
        tester.getSize(find.byType(CardHistoryTimeline)).height,
        lessThan(
          tester.view.physicalSize.height / tester.view.devicePixelRatio * 0.6,
        ),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('failed request shows the global snackbar and can be retried', (
    tester,
  ) async {
    when(() => repo.history('card_1')).thenThrow(
      const ApiFailure(kind: FailureKind.network, message: 'Connection lost'),
    );
    await pump(tester, history: true);
    expect(find.text('Connection lost'), findsWidgets);
    when(() => repo.history('card_1')).thenAnswer((_) async => []);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('No changes to this card yet.'), findsOneWidget);
  });
}
