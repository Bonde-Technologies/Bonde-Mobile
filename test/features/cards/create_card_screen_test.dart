import 'dart:async';

import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/services/logging_service.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/widgets/bonde_button.dart';
import 'package:bonde/core/widgets/bonde_snackbar.dart';
import 'package:bonde/core/widgets/bonde_time_picker_dialog.dart';
import 'package:bonde/features/cards/create_card_cubit.dart';
import 'package:bonde/features/cards/data/card_access.dart';
import 'package:bonde/features/cards/data/card_models.dart';
import 'package:bonde/features/cards/data/cards_repository.dart';
import 'package:bonde/features/cards/data/create_card_models.dart';
import 'package:bonde/features/cards/presentation/create_card_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/asset_mock.dart';
import '../../helpers/finance_confirmation.dart';
import '../../helpers/finance_owner_fixture.dart';
import '../../helpers/set_design_size.dart';
import 'cards_samples.dart';

final GetIt getIt = GetIt.instance;

class _MockRepo extends Mock implements CardsRepository {}

class _MockLog extends Mock implements LoggingService {}

class _RecordingFeedback extends UiFeedbackService {
  final List<(String, FeedbackType)> toasts = [];

  @override
  void showSnackBar(
    String message, {
    FeedbackType type = FeedbackType.info,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    toasts.add((message, type));
    super.showSnackBar(
      message,
      type: type,
      actionLabel: actionLabel,
      onAction: onAction,
    );
  }
}

void main() {
  late _MockRepo repo;
  late _MockLog log;
  late CreateCardCubit cubit;
  late _RecordingFeedback feedback;

  setUpAll(() {
    registerFallbackValue(const CreateCardRequest());
    registerFallbackValue(AddLockRequest.selfDestruct(1));
    registerFallbackValue(const AddMerchantRequest(merchantName: ''));
    registerFallbackValue(
      const AddCategoryRequest(category: CardRestrictedCategory.groceries),
    );
  });

  setUp(() {
    registerFinanceConfirmation();
    repo = _MockRepo();
    when(repo.creationAccess).thenAnswer((_) async => sampleCreationAccess);
    log = _MockLog();
    when(() => log.error(any(), any(), any())).thenReturn(null);
    cubit = CreateCardCubit(repo, log);
    feedback = _RecordingFeedback();
    getIt.registerSingleton<UiFeedbackService>(feedback);
    addTearDown(() async {
      await cubit.close();
      await getIt.reset();
    });
  });

  Future<void> pumpScreen(WidgetTester tester) async {
    setDesignSize(tester);
    mockImageAssets(tester);
    await tester.pumpWidget(
      ownedFinance(
        MaterialApp(
          theme: BondeTheme.dark(),
          scaffoldMessengerKey: AppGlobals.scaffoldMessengerKey,
          home: CreateCardScreen(cubit: cubit),
        ),
        id: 'owner',
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets(
    'only Verve is offered even when stale metadata includes another network',
    (tester) async {
      when(repo.creationAccess).thenAnswer(
        (_) async => const CardCreationAccess(
          plan: 'FREE',
          standardActive: 0,
          ruleBasedActive: 0,
          canCreateStandard: true,
          canCreateRuleBased: true,
          configured: true,
          customerReady: true,
          defaultBrand: 'Verve',
          programmes: [
            CardProgramme(brand: 'Verve', issueFee: '1000.00'),
            CardProgramme(brand: 'MasterCard', issueFee: '5.00'),
          ],
        ),
      );
      await pumpScreen(tester);
      expect(find.text('Issuance fee: 1000.00 NGN'), findsOneWidget);
      expect(find.text('Visa'), findsNothing);
      expect(find.text('Mastercard'), findsNothing);
      expect(cubit.cardRequest.brand, 'Verve');
    },
  );

  /// Scrolls [finder] into view (the details step is long) and taps it.
  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await completeFinanceConfirmation(tester);
    await tester.tap(finder);
    await tester.pumpAndSettle();
    await completeFinanceConfirmation(tester);
  }

  Future<void> tapContinue(WidgetTester tester) =>
      tap(tester, find.text('Continue'));

  Finder cta() => find.widgetWithText(BondeButton, 'Create Card');

  for (final interruption in ['background', 'cover', 'dispose']) {
    testWidgets(
      'card setup handoff cannot request PIN or create after $interruption',
      (tester) async {
        cubit.selectVariant(CardVariant.standard);
        cubit.setNickname('Fixture');
        cubit.goTo(CreateCardStep.review);
        await pumpScreen(tester);
        final gate = Completer<CardCreationAccess>();
        when(repo.creationAccess).thenAnswer((_) => gate.future);
        await tester.tap(cta());
        await tester.pump();
        if (interruption == 'background') {
          tester.binding.handleAppLifecycleStateChanged(
            AppLifecycleState.paused,
          );
          await tester.pump();
        }
        if (interruption == 'cover') {
          unawaited(
            Navigator.of(
              tester.element(find.byType(CreateCardScreen)),
            ).push<void>(
              MaterialPageRoute(
                builder: (_) => const Scaffold(body: Text('COVER')),
              ),
            ),
          );
          await tester.pumpAndSettle();
        }
        if (interruption == 'dispose') {
          await tester.pumpWidget(const SizedBox());
        }
        gate.complete(sampleCreationAccess);
        await tester.pumpAndSettle();
        verifyNever(
          () => repo.createCard(
            any(),
            passcode: any(named: 'passcode'),
            quotedFee: any(named: 'quotedFee'),
          ),
        );
        expect(find.textContaining('Create an NGN'), findsNothing);
        if (interruption == 'background') {
          tester.binding.handleAppLifecycleStateChanged(
            AppLifecycleState.resumed,
          );
          await tester.pumpAndSettle();
          expect(find.text('Back to cards'), findsOneWidget);
        }
        if (interruption == 'cover') expect(find.text('COVER'), findsOneWidget);
      },
    );
  }

  testWidgets('opening Create Card at capacity presents the new limit flow', (
    tester,
  ) async {
    when(repo.creationAccess).thenAnswer(
      (_) async => const CardCreationAccess(
        plan: 'FREE',
        standardActive: 1,
        ruleBasedActive: 2,
        standardLimit: 1,
        ruleBasedLimit: 2,
        canCreateStandard: false,
        canCreateRuleBased: false,
      ),
    );
    await pumpScreen(tester);
    await tester.pumpAndSettle();
    await completeFinanceConfirmation(tester);
    expect(find.text('Your active-card limit is reached'), findsOneWidget);
    expect(find.text('1 of 1'), findsOneWidget);
    expect(find.text('2 of 2'), findsOneWidget);
    expect(find.text('Upgrade to Premium'), findsOneWidget);
    verifyNever(
      () => repo.createCard(any(), passcode: '1234', quotedFee: '0.00'),
    );
  });

  for (final variant in CardVariant.values) {
    testWidgets('${variant.label} review shows its generated name and limits', (
      tester,
    ) async {
      cubit.selectVariant(variant);
      cubit.setMaxSpendLimit('10000');
      cubit.setMonthlyLimit('7000');
      cubit.goTo(CreateCardStep.review);
      await pumpScreen(tester);

      expect(find.text('${variant.label} Card'), findsOneWidget);
      expect(
        find.text('Per-purchase limit'),
        cubit.state.requiresMaxSpendLimit ? findsOneWidget : findsNothing,
      );
      expect(
        find.text('₦10,000.00'),
        cubit.state.requiresMaxSpendLimit ? findsOneWidget : findsNothing,
      );
      if (variant == CardVariant.budgetLocked) {
        expect(find.text('₦7,000.00'), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('validation errors use the shared toast service and can repeat', (
    tester,
  ) async {
    await pumpScreen(tester);
    await tapContinue(tester);
    await tapContinue(tester);

    expect(feedback.toasts, [
      ('Enter a maximum spending limit for the card.', FeedbackType.error),
    ]);
    expect(
      find.text('Enter a maximum spending limit for the card.'),
      findsOneWidget,
    );
    expect(cubit.state.step, CreateCardStep.rules);

    await tapContinue(tester);
    expect(feedback.toasts, hasLength(2));
    cubit.setNickname('Trip');
    await tester.pumpAndSettle();
    await completeFinanceConfirmation(tester);
    expect(feedback.toasts, hasLength(2));
    cubit.setMaxSpendLimit('10000');
    await tapContinue(tester);
    expect(cubit.state.step, CreateCardStep.review);
    expect(feedback.toasts, hasLength(2));
  });

  testWidgets('submit failures use the shared error toast', (tester) async {
    when(
      () => repo.createCard(any(), passcode: '1234', quotedFee: '0.00'),
    ).thenThrow(
      const ApiFailure(kind: FailureKind.server, message: 'Please try again.'),
    );
    cubit.selectVariant(CardVariant.standard);
    cubit.setNickname('Everyday');
    cubit.next();
    cubit.next();
    await pumpScreen(tester);
    await tap(tester, cta());

    expect(feedback.toasts, [('Please try again.', FeedbackType.error)]);
    expect(find.text('Please try again.'), findsOneWidget);
    expect(cubit.state.step, CreateCardStep.review);
  });

  group('details step', () {
    testWidgets('renders all six types and the continue CTA', (tester) async {
      await pumpScreen(tester);

      for (final CardVariant variant in CardVariant.values) {
        expect(find.text(variant.label), findsOneWidget);
      }
      expect(CardVariant.values.map((variant) => variant.label), <String>[
        'Standard',
        'Self-Destruct',
        'Merchant-Locked',
        'Time-Locked',
        'Category-Locked',
        'Budget-Locked',
      ]);
      expect(find.text('Continue'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('continue advances to the rules step', (tester) async {
      await pumpScreen(tester);

      await tapContinue(tester);

      expect(find.byType(TextField), findsWidgets);
      verifyNever(
        () => repo.createCard(any(), passcode: '1234', quotedFee: '0.00'),
      );
    });
  });

  group('self-destruct flow', () {
    testWidgets(
      'rules step counts uses, review summarises, submit wires the lock',
      (tester) async {
        when(
          () => repo.createCard(any(), passcode: '1234', quotedFee: '0.00'),
        ).thenAnswer((_) async => sampleCard(id: 'new_1'));

        await pumpScreen(tester);

        await tapContinue(tester);

        // Rules (self-destruct layout).
        expect(find.byType(TextField), findsWidgets);
        // Find the nickname field (first TextField in rules step is nickname)
        final nameField = find.byType(TextField).first;
        await tester.enterText(nameField, 'Trip card');
        await tester.enterText(
          find.byWidgetPredicate(
            (widget) =>
                widget is TextField &&
                widget.decoration?.hintText == 'e.g. 15000',
          ),
          '10000',
        );
        await tester.pumpAndSettle();
        await completeFinanceConfirmation(tester);

        // Rules (self-destruct layout).
        expect(find.text('Usage Limit'), findsOneWidget);
        // Multi-use default; set multi and 2 uses via radio/text if needed
        // Our implementation has radios and a number field; set via selecting multi-use or entering 2
        // Default is single-use (usage 1). To get 2 uses, set multi-use and enter 2
        await tap(
          tester,
          find.byWidgetPredicate(
            (widget) =>
                widget is Radio<UsageLimitType> &&
                widget.value == UsageLimitType.multiUse,
          ),
        );
        await tester.pumpAndSettle();
        await completeFinanceConfirmation(tester);
        final usesField = find.byWidgetPredicate(
          (w) => w is TextField && w.keyboardType == TextInputType.number,
        );
        await tester.enterText(usesField, '2');
        await tester.pumpAndSettle();
        await completeFinanceConfirmation(tester);

        // Review.
        await tapContinue(tester);
        expect(find.textContaining('Review Details'), findsOneWidget);
        expect(find.text('Trip card'), findsOneWidget);
        // Review should summarize usage
        expect(find.text('2'), findsOneWidget);
        expect(find.text('2 uses'), findsNothing);
        expect(find.text('₦10,000.00'), findsOneWidget);
        expect(
          tester.getTopLeft(find.text('Per-purchase limit')).dy,
          lessThan(tester.getTopLeft(find.text('Usage Limit')).dy),
        );

        // Submit.
        await tap(tester, cta());
        verify(
          () => repo.createCard(
            const CreateCardRequest(
              nickname: 'Trip card',
              configuration: {
                'config': {'usageLimit': 2},
                'merchants': <String>[],
                'categories': <String>[],
              },
              ruleType: CardLockType.selfDestruct,
              maxSpendLimit: '10000.00',
              monthlyLimit: null,
            ),
            passcode: '1234',
            quotedFee: '0.00',
          ),
        ).called(1);

        expect(
          find.text('Card request submitted. Refresh to check its status.'),
          findsOneWidget,
        );
      },
    );
  });

  group('budget flow', () {
    testWidgets('review explains when top-ups are disabled', (tester) async {
      cubit.selectVariant(CardVariant.budgetLocked);
      cubit.setMonthlyLimit('7000');
      cubit.setAllowTopUp(false);
      cubit.next();
      cubit.next();
      await pumpScreen(tester);

      expect(
        find.textContaining('Adding funds is disabled for this card.'),
        findsOneWidget,
      );
      expect(
        find.textContaining(
          'Adding funds does not increase the spending limit.',
        ),
        findsNothing,
      );
    });

    testWidgets('sends monthlyLimit on the card and in the lock', (
      tester,
    ) async {
      when(
        () => repo.createCard(any(), passcode: '1234', quotedFee: '0.00'),
      ).thenAnswer((_) async => sampleCard(id: 'new_1'));

      await pumpScreen(tester);

      await tap(tester, find.text('Budget-Locked'));
      // Continue to rules
      await tapContinue(tester);

      // Rules step: Card Name then Budget
      final nameField = find.byType(TextField).first;
      await tester.enterText(nameField, 'Rent');
      await tester.pumpAndSettle();
      await completeFinanceConfirmation(tester);

      final monthlyField = find.byWidgetPredicate(
        (w) => w is TextField && w.decoration?.hintText == 'e.g. 7000',
      );
      await tester.enterText(monthlyField, '7000');
      await tester.pumpAndSettle();
      await completeFinanceConfirmation(tester);
      await tapContinue(tester);

      expect(find.textContaining('Monthly Budget Limit'), findsOneWidget);
      expect(
        find.textContaining(
          'Adding funds does not increase the spending limit.',
        ),
        findsOneWidget,
      );
      await tap(tester, cta());

      verify(
        () => repo.createCard(
          const CreateCardRequest(
            nickname: 'Rent',
            configuration: {
              'config': {'monthlyLimit': '7000.00'},
              'merchants': <String>[],
              'categories': <String>[],
            },
            ruleType: CardLockType.budget,
            maxSpendLimit: null,
            monthlyLimit: '7000.00',
            allowTopUp: true,
            notifyHalfSpent: true,
            notifyLowBalance: true,
            notifyBudgetReached: true,
          ),
          passcode: '1234',
          quotedFee: '0.00',
        ),
      ).called(1);
    });
  });

  testWidgets('editing a time lock preserves the chosen time and seconds', (
    tester,
  ) async {
    final start = DateTime(2026, 12, 3, 9, 17, 42);
    cubit.selectVariant(CardVariant.timeLocked);
    cubit.setMaxSpendLimit('5000');
    cubit.setStart(start);
    cubit.setEnd(start.add(const Duration(days: 1)));
    cubit.next();
    await pumpScreen(tester);

    await tap(tester, find.textContaining('3 Dec 2026'));
    await tap(tester, find.text('Save'));
    final picker = tester.widget<BondeTimePickerDialog>(
      find.byType(BondeTimePickerDialog),
    );
    expect(picker.initialHour, 9);
    expect(picker.initialMinute, 17);
    expect(picker.initialSecond, 42);
    expect(picker.initialIsAm, isTrue);
    await tap(tester, find.text('Save'));
    expect(cubit.state.start, start);
    expect(tester.takeException(), isNull);
  });

  group('merchant flow', () {
    testWidgets(
      'unknown merchant remains a pending setup intent in the atomic request',
      (tester) async {
        when(
          () => repo.createCard(any(), passcode: '1234', quotedFee: '0.00'),
        ).thenAnswer((_) async => sampleCard(id: 'new_1'));

        await pumpScreen(tester);

        await tap(tester, find.text('Merchant-Locked'));
        await tapContinue(tester);

        final nameField = find.byType(TextField).first;
        await tester.enterText(nameField, 'Stores');
        await tester.enterText(
          find.byWidgetPredicate(
            (widget) =>
                widget is TextField &&
                widget.decoration?.hintText == 'e.g. 15000',
          ),
          '10000',
        );
        await tester.pumpAndSettle();
        await completeFinanceConfirmation(tester);

        await tester.enterText(
          find.byWidgetPredicate(
            (widget) =>
                widget is TextField &&
                widget.decoration?.labelText ==
                    'Merchant not listed? Enter its name',
          ),
          'Jumia',
        );
        await tester.pumpAndSettle();
        await tapContinue(tester);

        expect(find.textContaining('Allowed merchant'), findsOneWidget);
        await tap(tester, cta());

        final request =
            verify(
                  () => repo.createCard(
                    captureAny(),
                    passcode: '1234',
                    quotedFee: '0.00',
                  ),
                ).captured.single
                as CreateCardRequest;
        expect(request.configuration?['merchants'], isEmpty);
        expect(request.configuration?['pendingMerchantLabel'], 'Jumia');
      },
    );
  });

  group('category flow', () {
    testWidgets('category tiles toggle the allowlist in one atomic request', (
      tester,
    ) async {
      when(
        () => repo.createCard(any(), passcode: '1234', quotedFee: '0.00'),
      ).thenAnswer((_) async => sampleCard(id: 'new_1'));

      await pumpScreen(tester);

      await tap(tester, find.text('Category-Locked'));
      await tapContinue(tester);

      final nameField = find.byType(TextField).first;
      await tester.enterText(nameField, 'Food');
      await tester.enterText(
        find.byWidgetPredicate(
          (widget) =>
              widget is TextField &&
              widget.decoration?.hintText == 'e.g. 15000',
        ),
        '10000',
      );
      await tester.pumpAndSettle();
      await completeFinanceConfirmation(tester);

      await tap(tester, find.text('Groceries'));
      await tap(tester, find.text('Dining'));
      await tapContinue(tester);

      expect(find.textContaining('Allowed Categories'), findsOneWidget);
      await tap(tester, cta());

      final request =
          verify(
                () => repo.createCard(
                  captureAny(),
                  passcode: '1234',
                  quotedFee: '0.00',
                ),
              ).captured.single
              as CreateCardRequest;
      expect(request.configuration?['categories'], ['GROCERIES', 'DINING']);
    });
  });

  group('standard flow', () {
    testWidgets('rules step is informational and no lock is posted', (
      tester,
    ) async {
      when(
        () => repo.createCard(any(), passcode: '1234', quotedFee: '0.00'),
      ).thenAnswer((_) async => sampleCard(id: 'new_1'));
      await pumpScreen(tester);

      await tap(tester, find.text('Standard'));
      await tapContinue(tester);

      final nameField = find.byType(TextField).first;
      await tester.enterText(nameField, 'Plain');
      await tester.pumpAndSettle();
      await completeFinanceConfirmation(tester);
      await tapContinue(tester);

      expect(find.textContaining('Card Type'), findsOneWidget);
      await tap(tester, cta());

      expect(
        find.text('Card request submitted. Refresh to check its status.'),
        findsOneWidget,
      );
    });
  });
}
