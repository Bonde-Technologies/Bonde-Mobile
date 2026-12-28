import 'dart:async';

import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/network/paginated_response.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/logging_service.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/widgets/bonde_button.dart';
import 'package:bonde/core/widgets/skeleton.dart';
import 'package:bonde/features/cards/cards_list_cubit.dart';
import 'package:bonde/features/cards/create_card_cubit.dart';
import 'package:bonde/features/cards/data/card_models.dart';
import 'package:bonde/features/cards/data/cards_repository.dart';
import 'package:bonde/features/cards/data/create_card_models.dart';
import 'package:bonde/features/cards/presentation/card_assets.dart';
import 'package:bonde/features/cards/presentation/cards_screen.dart';
import 'package:bonde/features/cards/presentation/create_card_screen.dart';
import 'package:bonde/features/cards/presentation/widgets/agent_card_widget.dart';
import 'package:bonde/features/cards/presentation/widgets/card_png_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/asset_mock.dart';
import '../../helpers/finance_confirmation.dart';
import '../../helpers/finance_owner_fixture.dart';
import '../../helpers/set_design_size.dart';
import 'cards_samples.dart';

final GetIt getIt = GetIt.instance;

class _MockRepo extends Mock implements CardsRepository {}

class _MockLog extends Mock implements LoggingService {}

PaginatedResponse<CardDto> _page(List<CardDto> items) =>
    PaginatedResponse<CardDto>(
      items: items,
      total: items.length,
      page: 1,
      pageSize: 20,
      totalPages: 1,
    );

void main() {
  late _MockRepo repo;
  late _MockLog log;
  late CardsListCubit cubit;

  setUp(() {
    registerFinanceConfirmation();
    repo = _MockRepo();
    when(repo.creationAccess).thenAnswer((_) async => sampleCreationAccess);

    log = _MockLog();
    when(() => log.error(any(), any(), any())).thenReturn(null);
    when(
      () => repo.list(
        page: any(named: 'page'),
        pageSize: any(named: 'pageSize'),
        q: any(named: 'q'),
        filter: any(named: 'filter'),
      ),
    ).thenAnswer((_) async => _page(<CardDto>[]));
    when(
      () => repo.locks(any()),
    ).thenAnswer((_) async => const <CardLockDto>[]);

    cubit = CardsListCubit(repo, log);
    getIt.registerLazySingleton<UiFeedbackService>(UiFeedbackService.new);
    addTearDown(() async {
      await cubit.close();
      await getIt.reset();
    });
  });

  Finder filterButton() => find.byWidgetPredicate(
    (widget) => widget is CardPngIcon && widget.asset == CardAssets.filter,
  );

  Finder filterOption(String label, int wrapIndex) => find.descendant(
    of: find.byType(Wrap).at(wrapIndex),
    matching: find.text(label),
  );

  Future<void> pumpScreen(WidgetTester tester) async {
    setDesignSize(tester);
    mockImageAssets(tester);
    await tester.pumpWidget(
      MaterialApp(
        builder: (_, child) => ownedFinance(child!),
        theme: BondeTheme.dark(),
        scaffoldMessengerKey: AppGlobals.scaffoldMessengerKey,
        home: CardsScreen(cubit: cubit),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets('disposing the list screen discards a pending account response', (
    tester,
  ) async {
    final gate = Completer<PaginatedResponse<CardDto>>();
    when(
      () => repo.list(page: 1, pageSize: 20, q: '', filter: null),
    ).thenAnswer((_) => gate.future);
    await pumpScreen(tester);
    await tester.pumpWidget(const SizedBox());
    gate.complete(_page([sampleCard()]));
    await tester.pumpAndSettle();
    expect(cubit.state, isA<CardsListInitial>());
    verifyNever(() => repo.locks(any()));
    expect(tester.takeException(), isNull);
  });

  testWidgets('renders the loaded cards with their variants', (tester) async {
    when(
      () => repo.list(page: 1, pageSize: 20, q: '', filter: null),
    ).thenAnswer(
      (_) async => _page(<CardDto>[
        sampleCard(id: 'a1', last4: '4242', nickname: 'Weekend spending'),
        sampleCard(id: 'a2', last4: '9977', nickname: 'Groceries'),
      ]),
    );
    when(() => repo.locks('a1')).thenAnswer(
      (_) async => <CardLockDto>[sampleLock(lockType: CardLockType.merchant)],
    );

    await pumpScreen(tester);

    expect(find.text('Weekend spending'), findsOneWidget);
    expect(find.text('Groceries'), findsOneWidget);
    expect(find.text('•••• •••• •••• 4242'), findsOneWidget);
    expect(find.text('•••• •••• •••• 9977'), findsOneWidget);
    expect(find.text('Merchant-Locked'), findsOneWidget);
    expect(find.text('Standard'), findsOneWidget);
    final faces = find.byType(AgentCardWidget);
    expect(faces, findsNWidgets(2));
    expect(
      tester.getRect(faces.at(1)).top,
      greaterThanOrEqualTo(tester.getRect(faces.at(0)).bottom + 12),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows a skeleton while the list loads', (tester) async {
    final completer = Completer<PaginatedResponse<CardDto>>();
    when(
      () => repo.list(page: 1, pageSize: 20, q: '', filter: null),
    ).thenAnswer((_) => completer.future);

    await pumpScreen(tester);

    expect(find.byType(SkeletonBox), findsWidgets);

    completer.complete(_page(const <CardDto>[]));
    await tester.pumpAndSettle();

    expect(find.text('Your first card awaits'), findsOneWidget);
  });

  testWidgets('shows the empty state for an empty feed', (tester) async {
    await pumpScreen(tester);

    expect(find.text('Your first card awaits'), findsOneWidget);
    expect(find.text('Create new card'), findsOneWidget);
  });

  testWidgets('a failed load shows the error view and retries', (tester) async {
    when(() => repo.list(page: 1, pageSize: 20, q: '', filter: null)).thenThrow(
      const ApiFailure(kind: FailureKind.network, message: 'Offline'),
    );

    await pumpScreen(tester);

    expect(find.text('Offline'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);

    when(
      () => repo.list(page: 1, pageSize: 20, q: '', filter: null),
    ).thenAnswer((_) async => _page(<CardDto>[sampleCard()]));
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(find.text('Weekend spending'), findsOneWidget);
  });

  testWidgets('typing in search re-queries after the debounce', (tester) async {
    when(
      () => repo.list(page: 1, pageSize: 20, q: '', filter: null),
    ).thenAnswer((_) async => _page(<CardDto>[sampleCard()]));

    await pumpScreen(tester);

    await tester.enterText(find.byType(TextField), 'weekend');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    verify(
      () => repo.list(page: 1, pageSize: 20, q: 'weekend', filter: null),
    ).called(1);
  });

  testWidgets('an unmatched server search shows no matches, then clears', (
    tester,
  ) async {
    when(
      () => repo.list(page: 1, pageSize: 20, q: '', filter: null),
    ).thenAnswer((_) async => _page(<CardDto>[sampleCard()]));

    await pumpScreen(tester);
    await tester.enterText(find.byType(TextField), 'no-such-card');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    expect(find.text('No cards match'), findsOneWidget);
    expect(find.text('Your first card awaits'), findsNothing);
    expect(find.widgetWithText(BondeButton, 'Create a card'), findsNothing);

    await tester.enterText(find.byType(TextField), '');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    expect(find.text('Weekend spending'), findsOneWidget);
    expect(find.text('No cards match'), findsNothing);
  });

  testWidgets('the filter sheet applies a status filter server-side', (
    tester,
  ) async {
    when(
      () => repo.list(page: 1, pageSize: 20, q: '', filter: null),
    ).thenAnswer((_) async => _page(<CardDto>[sampleCard()]));
    when(
      () => repo.list(
        page: 1,
        pageSize: 20,
        q: '',
        filter: 'effectiveStatus:ACTIVE',
      ),
    ).thenAnswer((_) async => _page(<CardDto>[sampleCard(id: 'paused_1')]));

    await pumpScreen(tester);

    await tester.tap(filterButton());
    await tester.pumpAndSettle();

    await tester.tap(filterOption('Active', 1));
    await tester.pump();
    await tester.tap(find.text('Apply Filter'));
    await tester.pumpAndSettle();

    verify(
      () => repo.list(
        page: 1,
        pageSize: 20,
        q: '',
        filter: 'effectiveStatus:ACTIVE',
      ),
    ).called(1);
  });

  testWidgets('the rules filter hides non-matching cards client-side', (
    tester,
  ) async {
    when(
      () => repo.list(page: 1, pageSize: 20, q: '', filter: null),
    ).thenAnswer(
      (_) async => _page(<CardDto>[
        sampleCard(id: 'a1', last4: '4242'),
        sampleCard(id: 'a2', last4: '9977'),
      ]),
    );
    when(() => repo.locks('a1')).thenAnswer(
      (_) async => <CardLockDto>[sampleLock(lockType: CardLockType.merchant)],
    );

    await pumpScreen(tester);

    expect(find.text('•••• •••• •••• 4242'), findsOneWidget);
    expect(find.text('•••• •••• •••• 9977'), findsOneWidget);

    await tester.tap(filterButton());
    await tester.pumpAndSettle();
    await tester.tap(filterOption('Merchant-Locked', 0));
    await tester.pump();
    await tester.tap(find.text('Apply Filter'));
    await tester.pumpAndSettle();

    expect(find.text('•••• •••• •••• 4242'), findsOneWidget);
    expect(find.text('•••• •••• •••• 9977'), findsNothing);
    expect(find.text('No cards match'), findsNothing);
  });

  testWidgets('Expired selects cards whose expiry date has passed', (
    tester,
  ) async {
    final cards = <CardDto>[
      sampleCard(
        id: 'a1',
        expirationDate: DateTime.now().add(const Duration(days: 1)),
      ),
      sampleCard(
        id: 'a2',
        last4: '9977',
        expirationDate: DateTime.now().subtract(const Duration(days: 1)),
      ),
    ];
    when(
      () => repo.list(page: 1, pageSize: 20, q: '', filter: null),
    ).thenAnswer((_) async => _page(cards));
    when(
      () => repo.list(
        page: 1,
        pageSize: 20,
        q: '',
        filter: 'effectiveStatus:EXPIRED',
      ),
    ).thenAnswer((_) async => _page(cards));
    await pumpScreen(tester);
    await tester.tap(filterButton());
    await tester.pumpAndSettle();
    await tester.tap(filterOption('Expired', 1));
    await tester.tap(find.text('Apply Filter'));
    await tester.pumpAndSettle();
    expect(find.text('•••• •••• •••• 9977'), findsOneWidget);
    expect(find.text('•••• •••• •••• 4242'), findsNothing);
  });

  testWidgets('Reset clears the staged type and status filters', (
    tester,
  ) async {
    when(
      () => repo.list(page: 1, pageSize: 20, q: '', filter: null),
    ).thenAnswer(
      (_) async => _page(<CardDto>[
        sampleCard(id: 'a1'),
        sampleCard(id: 'a2', last4: '9977'),
      ]),
    );
    await pumpScreen(tester);
    await tester.tap(filterButton());
    await tester.pumpAndSettle();
    await tester.tap(filterOption('Merchant-Locked', 0));
    await tester.tap(filterOption('Destroyed', 1));
    await tester.tap(find.text('Reset'));
    await tester.pump();
    expect(find.text('Filter cards'), findsOneWidget);
    await tester.tap(find.text('Apply Filter'));
    await tester.pumpAndSettle();
    expect(find.text('•••• •••• •••• 4242'), findsOneWidget);
    expect(find.text('•••• •••• •••• 9977'), findsOneWidget);
    expect(cubit.filter.isDefault, isTrue);
  });

  testWidgets('tapping a card opens the card detail route', (tester) async {
    when(
      () => repo.list(page: 1, pageSize: 20, q: '', filter: null),
    ).thenAnswer((_) async => _page(<CardDto>[sampleCard(id: 'card_1')]));

    final router = GoRouter(
      initialLocation: AppRoutes.cards,
      routes: <RouteBase>[
        GoRoute(
          path: AppRoutes.cards,
          builder: (_, _) => CardsScreen(cubit: cubit),
        ),
        GoRoute(
          path: AppRoutes.cardDetail,
          builder: (_, _) => const Scaffold(body: Text('card detail stub')),
        ),
        GoRoute(
          path: AppRoutes.createCard,
          builder: (_, _) => const Scaffold(body: Text('create card stub')),
        ),
      ],
    );

    setDesignSize(tester);
    mockImageAssets(tester);
    await tester.pumpWidget(
      MaterialApp.router(
        builder: (_, child) => ownedFinance(child!),
        theme: BondeTheme.dark(),
        scaffoldMessengerKey: AppGlobals.scaffoldMessengerKey,
        routerConfig: router,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    await tester.tap(find.text('Weekend spending'));
    await tester.pumpAndSettle();

    expect(find.text('card detail stub'), findsOneWidget);
  });

  testWidgets('returning from the create wizard refreshes the list', (
    tester,
  ) async {
    when(
      () => repo.list(page: 1, pageSize: 20, q: '', filter: null),
    ).thenAnswer((_) async => _page(<CardDto>[sampleCard(id: 'card_1')]));

    final router = GoRouter(
      initialLocation: AppRoutes.cards,
      routes: <RouteBase>[
        GoRoute(
          path: AppRoutes.cards,
          builder: (_, _) => CardsScreen(cubit: cubit),
        ),
        GoRoute(
          path: AppRoutes.createCard,
          builder: (context, _) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => context.pop(),
                child: const Text('close create'),
              ),
            ),
          ),
        ),
      ],
    );

    setDesignSize(tester);
    mockImageAssets(tester);
    await tester.pumpWidget(
      MaterialApp.router(
        builder: (_, child) => ownedFinance(child!),
        theme: BondeTheme.dark(),
        scaffoldMessengerKey: AppGlobals.scaffoldMessengerKey,
        routerConfig: router,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    await tester.tap(find.byTooltip('Create a card'));
    await tester.pumpAndSettle();
    expect(find.text('close create'), findsOneWidget);

    await tester.tap(find.text('close create'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    // One initial load, then a refresh when the wizard route pops.
    verify(
      () => repo.list(page: 1, pageSize: 20, q: '', filter: null),
    ).called(2);
  });

  testWidgets('successful card creation returns to the refreshed list', (
    tester,
  ) async {
    registerFallbackValue(const CreateCardRequest());
    final createCubit = CreateCardCubit(repo, log)
      ..selectVariant(CardVariant.standard);
    addTearDown(createCubit.close);
    var created = false;
    final newCard = sampleCard(id: 'new_1', nickname: 'Standard Card');
    when(
      () => repo.createCard(any(), passcode: '1234', quotedFee: '0.00'),
    ).thenAnswer((_) async {
      created = true;
      return newCard;
    });
    when(
      () => repo.list(page: 1, pageSize: 20, q: '', filter: null),
    ).thenAnswer((_) async => _page(created ? [newCard] : []));

    final router = GoRouter(
      initialLocation: AppRoutes.cards,
      routes: <RouteBase>[
        GoRoute(
          path: AppRoutes.cards,
          builder: (_, _) => CardsScreen(cubit: cubit),
        ),
        GoRoute(
          path: AppRoutes.createCard,
          builder: (_, _) => CreateCardScreen(cubit: createCubit),
        ),
      ],
    );
    addTearDown(router.dispose);
    setDesignSize(tester);
    mockImageAssets(tester);
    await tester.pumpWidget(
      ownedFinance(
        MaterialApp.router(
          builder: (_, child) => ownedFinance(child!),
          theme: BondeTheme.dark(),
          scaffoldMessengerKey: AppGlobals.scaffoldMessengerKey,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Your first card awaits'), findsOneWidget);

    await tester.tap(find.byTooltip('Create a card'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create Card').last);
    await tester.pumpAndSettle();
    await completeFinanceConfirmation(tester);

    expect(find.byType(CreateCardScreen), findsNothing);
    expect(find.text('Standard Card'), findsOneWidget);
    expect(find.text('Your first card awaits'), findsNothing);
    verify(
      () => repo.list(page: 1, pageSize: 20, q: '', filter: null),
    ).called(2);
    verify(() => repo.locks('new_1')).called(1);
  });
}
