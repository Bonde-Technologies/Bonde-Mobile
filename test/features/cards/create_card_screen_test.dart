import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/services/logging_service.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/widgets/bonde_button.dart';
import 'package:bonde/features/cards/create_card_cubit.dart';
import 'package:bonde/features/cards/data/card_models.dart';
import 'package:bonde/features/cards/data/cards_repository.dart';
import 'package:bonde/features/cards/data/create_card_models.dart';
import 'package:bonde/features/cards/presentation/create_card_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/asset_mock.dart';
import '../../helpers/set_design_size.dart';
import 'cards_samples.dart';

final GetIt getIt = GetIt.instance;

class _MockRepo extends Mock implements CardsRepository {}

class _MockLog extends Mock implements LoggingService {}

void main() {
  late _MockRepo repo;
  late _MockLog log;
  late CreateCardCubit cubit;

  setUpAll(() {
    registerFallbackValue(const CreateCardRequest());
    registerFallbackValue(AddLockRequest.selfDestruct(1));
    registerFallbackValue(const AddMerchantRequest(merchantName: ''));
    registerFallbackValue(
      const AddCategoryRequest(category: CardRestrictedCategory.groceries),
    );
  });

  setUp(() {
    repo = _MockRepo();
    log = _MockLog();
    when(() => log.error(any(), any(), any())).thenReturn(null);
    cubit = CreateCardCubit(repo, log);
    getIt.registerLazySingleton<UiFeedbackService>(UiFeedbackService.new);
    addTearDown(() async {
      await cubit.close();
      await getIt.reset();
    });
  });

  Future<void> pumpScreen(WidgetTester tester) async {
    setDesignSize(tester);
    mockImageAssets(tester);
    await tester.pumpWidget(
      MaterialApp(
        theme: BondeTheme.dark(),
        scaffoldMessengerKey: AppGlobals.scaffoldMessengerKey,
        home: CreateCardScreen(cubit: cubit),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  /// Scrolls [finder] into view (the details step is long) and taps it.
  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> tapContinue(WidgetTester tester) =>
      tap(tester, find.text('Continue'));

  Finder cta() => find.widgetWithText(BondeButton, 'Create card');

  group('details step', () {
    testWidgets('renders the nickname field, optional cap and all six types', (
      tester,
    ) async {
      await pumpScreen(tester);

      expect(find.text('Card nickname'), findsOneWidget);
      expect(find.text('Maximum spend limit (optional)'), findsOneWidget);
      for (final CardVariant variant in CardVariant.values) {
        expect(find.text(variant.label), findsOneWidget);
      }
      expect(find.text('Continue'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a blank nickname blocks continue with an inline error', (
      tester,
    ) async {
      await pumpScreen(tester);

      await tapContinue(tester);

      expect(find.text('Give your card a nickname.'), findsOneWidget);
      expect(find.text('Card type'), findsOneWidget);
      verifyNever(() => repo.createCard(any()));
    });
  });

  group('self-destruct flow', () {
    testWidgets('rules step counts uses, review summarises, submit wires the lock', (
      tester,
    ) async {
      when(
        () => repo.createCard(any()),
      ).thenAnswer((_) async => sampleCard(id: 'new_1'));
      when(() => repo.addLock('new_1', any())).thenAnswer(
        (_) async => sampleLock(lockType: CardLockType.selfDestruct),
      );
      await pumpScreen(tester);

      await tester.enterText(find.byType(TextField).first, 'Trip card');
      await tapContinue(tester);

      // Rules (self-destruct layout).
      expect(find.text('Uses before self-destruct'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.add_rounded)); // 2 uses
      await tester.pumpAndSettle();

      // Review.
      await tapContinue(tester);
      expect(find.text('Review & create'), findsOneWidget);
      expect(find.text('Trip card'), findsOneWidget);
      expect(find.text('Self-destructs after 2 uses'), findsOneWidget);

      // Submit.
      await tap(tester, cta());
      verify(
        () => repo.createCard(
          const CreateCardRequest(
            nickname: 'Trip card',
            maxSpendLimit: null,
            monthlyLimit: null,
          ),
        ),
      ).called(1);
      verify(() => repo.addLock('new_1', AddLockRequest.selfDestruct(2)))
          .called(1);
      expect(find.text('Card created.'), findsOneWidget);
    });
  });

  group('budget flow', () {
    testWidgets('sends monthlyLimit on the card and in the lock', (tester) async {
      when(
        () => repo.createCard(any()),
      ).thenAnswer((_) async => sampleCard(id: 'new_1'));
      when(() => repo.addLock('new_1', any())).thenAnswer(
        (_) async => sampleLock(lockType: CardLockType.budget),
      );
      await pumpScreen(tester);

      await tap(tester, find.text('Budget-Locked'));
      expect(find.text('Maximum spend limit (optional)'), findsNothing);

      await tester.enterText(find.byType(TextField).first, 'Rent');
      await tapContinue(tester);

      final monthlyField = find.byWidgetPredicate(
        (w) => w is TextField && w.decoration?.hintText == 'e.g. 7000',
      );
      await tester.enterText(monthlyField, '7000');
      await tester.pumpAndSettle();
      await tapContinue(tester);

      expect(find.text('Monthly budget'), findsOneWidget);
      await tap(tester, cta());

      verify(
        () => repo.createCard(
          const CreateCardRequest(
            nickname: 'Rent',
            maxSpendLimit: null,
            monthlyLimit: '7000.00',
          ),
        ),
      ).called(1);
      verify(() => repo.addLock('new_1', AddLockRequest.budget('7000.00')))
          .called(1);
    });
  });

  group('merchant flow', () {
    testWidgets('free-text merchants become chips and per-entry posts', (
      tester,
    ) async {
      when(
        () => repo.createCard(any()),
      ).thenAnswer((_) async => sampleCard(id: 'new_1'));
      when(() => repo.addLock('new_1', any())).thenAnswer(
        (_) async => sampleLock(lockType: CardLockType.merchant),
      );
      when(() => repo.addMerchant('new_1', any())).thenAnswer(
        (_) async => sampleMerchant(merchantName: 'Jumia'),
      );
      await pumpScreen(tester);

      await tap(tester, find.text('Merchant-Locked'));
      await tester.enterText(find.byType(TextField).first, 'Stores');
      await tapContinue(tester);

      final merchantField = find.byWidgetPredicate(
        (w) => w is TextField && w.decoration?.hintText == 'e.g. Jumia',
      );
      await tester.enterText(merchantField, 'Jumia');
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.add_rounded));
      await tester.pumpAndSettle();

      expect(find.widgetWithText(InputChip, 'Jumia'), findsOneWidget);
      await tapContinue(tester);

      expect(find.text('Only with Jumia'), findsOneWidget);
      await tap(tester, cta());

      verify(() => repo.addLock('new_1', AddLockRequest.merchant())).called(1);
      verify(
        () => repo.addMerchant(
          'new_1',
          const AddMerchantRequest(merchantName: 'Jumia'),
        ),
      ).called(1);
    });
  });

  group('category flow', () {
    testWidgets('category tiles toggle the allowlist and post per selection', (
      tester,
    ) async {
      when(
        () => repo.createCard(any()),
      ).thenAnswer((_) async => sampleCard(id: 'new_1'));
      when(() => repo.addLock('new_1', any())).thenAnswer(
        (_) async => sampleLock(lockType: CardLockType.category),
      );
      when(() => repo.addCategory('new_1', any())).thenAnswer(
        (_) async => sampleCategory(),
      );
      await pumpScreen(tester);

      await tap(tester, find.text('Category-Locked'));
      await tester.enterText(find.byType(TextField).first, 'Food');
      await tapContinue(tester);

      await tap(tester, find.text('Groceries'));
      await tap(tester, find.text('Dining'));
      await tapContinue(tester);

      expect(find.text('Only in Groceries, Dining'), findsOneWidget);
      await tap(tester, cta());

      verify(() => repo.addLock('new_1', AddLockRequest.category())).called(1);
      verify(
        () => repo.addCategory(
          'new_1',
          const AddCategoryRequest(category: CardRestrictedCategory.groceries),
        ),
      ).called(1);
      verify(
        () => repo.addCategory(
          'new_1',
          const AddCategoryRequest(category: CardRestrictedCategory.dining),
        ),
      ).called(1);
    });
  });

  group('standard flow', () {
    testWidgets('rules step is informational and no lock is posted', (
      tester,
    ) async {
      when(
        () => repo.createCard(any()),
      ).thenAnswer((_) async => sampleCard(id: 'new_1'));
      await pumpScreen(tester);

      await tap(tester, find.text('Standard'));
      await tester.enterText(find.byType(TextField).first, 'Plain');
      await tapContinue(tester);

      expect(
        find.textContaining('A standard card has no spending rules'),
        findsOneWidget,
      );
      await tapContinue(tester);

      expect(find.text('No rules'), findsOneWidget);
      await tap(tester, cta());

      verifyNever(() => repo.addLock(any(), any()));
      verifyNever(() => repo.addMerchant(any(), any()));
      verifyNever(() => repo.addCategory(any(), any()));
      expect(find.text('Card created.'), findsOneWidget);
    });
  });
}