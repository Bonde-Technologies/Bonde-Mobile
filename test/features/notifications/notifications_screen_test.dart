import 'dart:async';

import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/network/paginated_response.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/logging_service.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/widgets/skeleton.dart';
import 'package:bonde/features/notifications/data/notification_item.dart';
import 'package:bonde/features/notifications/data/notifications_repository.dart';
import 'package:bonde/features/notifications/notification_cubit.dart';
import 'package:bonde/features/notifications/presentation/notification_card.dart';
import 'package:bonde/features/notifications/presentation/notifications_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/asset_mock.dart';
import '../../helpers/finance_confirmation.dart';
import '../../helpers/set_design_size.dart';

final GetIt getIt = GetIt.instance;

const List<String> _iconAssets = <String>[
  'assets/icons/notification/bell.png',
  'assets/icons/notification/chart.png',
  'assets/icons/notification/check.png',
  'assets/icons/notification/failure.png',
  'assets/icons/notification/phone_outline.png',
  'assets/icons/notification/renewal.png',
  'assets/icons/notification/security.png',
  'assets/icons/notification/subscription.png',
];

class _MockRepo extends Mock implements NotificationsRepository {}

class _MockLog extends Mock implements LoggingService {}

NotificationItem _item({
  required String id,
  required String title,
  String content = '',
  NotificationStatus status = NotificationStatus.unread,
  NotificationType type = NotificationType.system,
  Map<String, dynamic>? metadata,
}) => NotificationItem(
  id: id,
  title: title,
  content: content,
  status: status,
  type: type,
  metadata: metadata,
  createdAt: DateTime.now(),
);

/// A card purchase that has an outstanding approval: the only notification shape
/// that should ever render Approve/Decline.
final NotificationItem _pendingApproval = _item(
  id: 'n_approval',
  title: 'A card purchase needs your approval',
  content: '₦50,000.00 card purchase is waiting for you.',
  type: NotificationType.transaction,
  metadata: <String, dynamic>{
    'action': 'finance.authorization.request',
    'live': true,
    'entityType': 'finance_authorization',
    'entityId': 'approval_1',
  },
);

PaginatedResponse<NotificationItem> _pageOf(
  List<NotificationItem> items, {
  bool more = false,
}) => PaginatedResponse<NotificationItem>(
  items: items,
  total: items.length,
  page: 1,
  pageSize: 20,
  totalPages: more ? 2 : 1,
);

void main() {
  late _MockRepo repo;
  late _MockLog log;
  late NotificationCubit cubit;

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
        q: any(named: 'q'),
      ),
    ).thenAnswer((_) async => _pageOf(<NotificationItem>[]));
    when(() => repo.markRead(any())).thenAnswer((invocation) async {
      final id = invocation.positionalArguments.first as String;
      return _item(
        id: id,
        title: 'Notification $id',
        status: NotificationStatus.read,
      );
    });
    when(
      () => repo.decideApproval(
        approvalId: any(named: 'approvalId'),
        approve: any(named: 'approve'),
        passcode: any(named: 'passcode'),
      ),
    ).thenAnswer((_) async {});

    getIt.registerSingleton<NotificationsRepository>(repo);
    getIt.registerLazySingleton<UiFeedbackService>(UiFeedbackService.new);
    cubit = NotificationCubit(repo, log);
    addTearDown(() async {
      await cubit.close();
      await getIt.reset();
    });
  });

  Future<void> pumpScreen(WidgetTester tester) async {
    setDesignSize(tester);
    mockImageAssets(tester, assets: _iconAssets);
    await tester.pumpWidget(
      MaterialApp(
        theme: BondeTheme.dark(),
        scaffoldMessengerKey: AppGlobals.scaffoldMessengerKey,
        home: NotificationsScreen(cubit: cubit),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  for (final directEntry in [true, false]) {
    testWidgets(
      'back reaches Home after ${directEntry ? 'direct entry' : 'push'}',
      (tester) async {
        setDesignSize(tester);
        mockImageAssets(tester, assets: _iconAssets);
        final router = GoRouter(
          initialLocation: directEntry
              ? AppRoutes.notifications
              : AppRoutes.home,
          routes: [
            GoRoute(
              path: AppRoutes.home,
              builder: (_, _) => const Scaffold(body: Text('Home destination')),
            ),
            GoRoute(
              path: AppRoutes.notifications,
              builder: (_, _) => NotificationsScreen(cubit: cubit),
            ),
          ],
        );
        addTearDown(router.dispose);
        await tester.pumpWidget(
          MaterialApp.router(theme: BondeTheme.dark(), routerConfig: router),
        );
        if (!directEntry) {
          unawaited(router.push(AppRoutes.notifications));
        }
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();

        expect(find.text('Home destination'), findsOneWidget);
        expect(router.routeInformationProvider.value.uri.path, AppRoutes.home);
      },
    );
  }

  testWidgets('renders the notification cards from the feed', (tester) async {
    when(
      () => repo.list(page: 1, pageSize: 20, filter: null, q: null),
    ).thenAnswer(
      (_) async => _pageOf(<NotificationItem>[
        _item(
          id: 'n1',
          title: 'Deposit received',
          content: '₦10,000.00 credited',
        ),
        _item(id: 'n2', title: 'Card funded', status: NotificationStatus.read),
      ]),
    );

    await pumpScreen(tester);

    expect(find.text('All Notifications'), findsOneWidget);
    expect(find.text('Unread'), findsOneWidget);
    expect(find.text('Deposit received'), findsOneWidget);
    expect(find.text('Card funded'), findsOneWidget);
    expect(find.text('Today'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'the unread tab refetches with status:UNREAD and hides read items',
    (tester) async {
      when(
        () => repo.list(page: 1, pageSize: 20, filter: null, q: null),
      ).thenAnswer(
        (_) async => _pageOf(<NotificationItem>[
          _item(id: 'n1', title: 'Unread note'),
          _item(id: 'n2', title: 'Read note', status: NotificationStatus.read),
        ]),
      );
      when(
        () =>
            repo.list(page: 1, pageSize: 20, filter: 'status:UNREAD', q: null),
      ).thenAnswer(
        (_) async =>
            _pageOf(<NotificationItem>[_item(id: 'n1', title: 'Unread note')]),
      );

      await pumpScreen(tester);
      expect(find.text('Read note'), findsOneWidget);

      await tester.tap(find.text('Unread'));
      await tester.pumpAndSettle();
      await completeFinanceConfirmation(tester);

      verify(
        () =>
            repo.list(page: 1, pageSize: 20, filter: 'status:UNREAD', q: null),
      ).called(1);
      expect(find.text('Unread note'), findsOneWidget);
      expect(find.text('Read note'), findsNothing);
    },
  );

  testWidgets('tapping a card marks it read', (tester) async {
    when(
      () => repo.list(page: 1, pageSize: 20, filter: null, q: null),
    ).thenAnswer(
      (_) async =>
          _pageOf(<NotificationItem>[_item(id: 'n1', title: 'Unread note')]),
    );

    await pumpScreen(tester);
    await tester.tap(find.text('Unread note'));
    await tester.pumpAndSettle();
    await completeFinanceConfirmation(tester);

    verify(() => repo.markRead('n1')).called(1);
  });

  testWidgets('shows the unread badge count in the tab', (tester) async {
    when(
      () => repo.list(page: 1, pageSize: 20, filter: null, q: null),
    ).thenAnswer(
      (_) async => _pageOf(<NotificationItem>[
        _item(id: 'n1', title: 'One'),
        _item(id: 'n2', title: 'Two'),
        _item(id: 'n3', title: 'Three', status: NotificationStatus.read),
      ]),
    );

    await pumpScreen(tester);

    expect(find.text('2'), findsOneWidget);
  });

  testWidgets('approving an approval decision calls the approvals API', (
    tester,
  ) async {
    when(
      () => repo.list(page: 1, pageSize: 20, filter: null, q: null),
    ).thenAnswer((_) async => _pageOf(<NotificationItem>[_pendingApproval]));

    await pumpScreen(tester);
    await tester.tap(find.text('Approve'));
    await tester.pumpAndSettle();
    await completeFinanceConfirmation(tester);

    verify(
      () => repo.decideApproval(
        approvalId: 'approval_1',
        approve: true,
        passcode: '1234',
      ),
    ).called(1);
  });

  testWidgets('declining an approval decision calls the approvals API', (
    tester,
  ) async {
    when(
      () => repo.list(page: 1, pageSize: 20, filter: null, q: null),
    ).thenAnswer((_) async => _pageOf(<NotificationItem>[_pendingApproval]));

    await pumpScreen(tester);
    await tester.tap(find.text('Decline'));
    await tester.pumpAndSettle();
    await completeFinanceConfirmation(tester);

    verify(
      () => repo.decideApproval(
        approvalId: 'approval_1',
        approve: false,
        passcode: '1234',
      ),
    ).called(1);
  });

  testWidgets('informational notifications render no action buttons', (
    tester,
  ) async {
    when(
      () => repo.list(page: 1, pageSize: 20, filter: null, q: null),
    ).thenAnswer(
      (_) async => _pageOf(<NotificationItem>[
        _item(
          id: 'n1',
          title: 'Deposit received',
          type: NotificationType.transaction,
        ),
      ]),
    );

    await pumpScreen(tester);

    expect(find.byType(NotificationCard), findsOneWidget);
    expect(find.text('Approve'), findsNothing);
    expect(find.text('Decline'), findsNothing);
  });

  testWidgets('uses the notification icon matching the item', (tester) async {
    when(
      () => repo.list(page: 1, pageSize: 20, filter: null, q: null),
    ).thenAnswer(
      (_) async => _pageOf(<NotificationItem>[
        _item(id: 'n1', title: 'Card funded', type: NotificationType.card),
      ]),
    );

    await pumpScreen(tester);

    final Image image = tester.widget<Image>(
      find.descendant(
        of: find.byType(NotificationCard),
        matching: find.byType(Image),
      ),
    );
    expect(
      (image.image as AssetImage).assetName,
      'assets/icons/notification/security.png',
    );
  });

  testWidgets('shows the empty state for an empty feed', (tester) async {
    await pumpScreen(tester);

    expect(find.text("You're all caught up"), findsOneWidget);
  });

  testWidgets('shows a skeleton while the feed is loading', (tester) async {
    final completer = Completer<PaginatedResponse<NotificationItem>>();
    when(
      () => repo.list(page: 1, pageSize: 20, filter: null, q: null),
    ).thenAnswer((_) => completer.future);

    setDesignSize(tester);
    mockImageAssets(tester, assets: _iconAssets);
    await tester.pumpWidget(
      MaterialApp(
        theme: BondeTheme.dark(),
        scaffoldMessengerKey: AppGlobals.scaffoldMessengerKey,
        home: NotificationsScreen(cubit: cubit),
      ),
    );
    await tester.pump();

    expect(find.byType(SkeletonBox), findsWidgets);
    expect(find.byType(NotificationCard), findsNothing);

    completer.complete(_pageOf(<NotificationItem>[]));
    await tester.pumpAndSettle();
    await completeFinanceConfirmation(tester);

    expect(find.text("You're all caught up"), findsOneWidget);
  });

  testWidgets('a failed load shows the error view and retries', (tester) async {
    when(
      () => repo.list(page: 1, pageSize: 20, filter: null, q: null),
    ).thenThrow(
      const ApiFailure(
        kind: FailureKind.network,
        message: 'No internet connection.',
      ),
    );

    await pumpScreen(tester);

    expect(find.text('Try again'), findsOneWidget);
  });
}
