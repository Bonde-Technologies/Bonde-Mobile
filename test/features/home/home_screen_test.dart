import 'dart:async';

import 'package:bonde/core/config/app_config.dart';
import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/models/session_state.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/network/dio_provider.dart';
import 'package:bonde/core/network/paginated_response.dart';
import 'package:bonde/core/notifications/push_service.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/logging_service.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/storage/token_storage.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/utils/responsive.dart';
import 'package:bonde/core/widgets/bonde_transaction_card.dart';
import 'package:bonde/core/widgets/bonde_transaction_tile.dart';
import 'package:bonde/core/widgets/skeleton.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/home/data/home_models.dart';
import 'package:bonde/features/home/data/home_repository.dart';
import 'package:bonde/features/home/presentation/home_cubit.dart';
import 'package:bonde/features/home/presentation/home_screen.dart';
import 'package:bonde/features/home/presentation/widgets/home_quick_actions.dart';
import 'package:bonde/features/home/presentation/widgets/home_verify_banner.dart';
import 'package:bonde/features/home/presentation/widgets/kyc_banner.dart';
import 'package:bonde/features/home/presentation/widgets/phone_verification_banner.dart';
import 'package:bonde/features/notifications/data/notification_item.dart';
import 'package:bonde/features/notifications/data/notifications_repository.dart';
import 'package:bonde/features/notifications/notification_cubit.dart';
import 'package:bonde/features/notifications/presentation/notification_permission_screen.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/asset_mock.dart';
import '../../helpers/fake_push_service.dart';

final GetIt getIt = GetIt.instance;

const AppConfig _kConfig = AppConfig(
  apiBaseUrl: 'http://localhost:3001/api',
  supabaseUrl: '',
  socketUrl: '',
  flavor: AppFlavor.dev,
  appName: 'Bonde',
);

class _MockHomeRepository extends Mock implements HomeRepository {}

class _MockNotificationsRepository extends Mock
    implements NotificationsRepository {}

class _MockLoggingService extends Mock implements LoggingService {}

class _MockSessionCubit extends Mock implements SessionCubit {}

class _NullTokenStorage implements TokenStorage {
  @override
  Future<void> clearAll() async {}

  @override
  Future<DateTime?> readExpiry() async => null;

  @override
  Future<String?> readRefreshToken() async => null;

  @override
  Future<String?> readAccessToken() async => null;

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
    required DateTime expiry,
  }) async {}
}

/// Records verification resends so the rate-limit-sensitive flow can be
/// asserted without a network.
class _RecordingApiClient extends ApiClient {
  _RecordingApiClient()
    : super(DioProvider(config: _kConfig, tokenStorage: _NullTokenStorage()));

  final List<String> postedPaths = <String>[];
  final List<Map<String, dynamic>> postedBodies = <Map<String, dynamic>>[];
  ApiFailure? nextError;

  @override
  Future<Response<T>> post<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
    bool showProcessing = true,
  }) async {
    postedPaths.add(path);
    if (data is Map<String, dynamic>) postedBodies.add(data);
    final error = nextError;
    if (error != null) throw error;
    return Response<T>(
      requestOptions: RequestOptions(path: path),
      statusCode: 200,
      data: <String, dynamic>{'status': 'sent'} as T,
    );
  }
}

const UserProfile _verified = UserProfile(
  fullName: 'Ada Lovelace',
  email: 'ada@example.com',
  emailVerified: true,
  phoneVerified: true,
  identityVerified: true,
);

const UserProfile _unverified = UserProfile(
  fullName: 'Ada Lovelace',
  email: 'ada@example.com',
  emailVerified: false,
  phoneVerified: true,
  identityVerified: true,
);

/// Email is fine; only the phone is outstanding. This is the state a returning
/// user lands in after logging in with an unverified number.
const UserProfile _phoneUnverified = UserProfile(
  fullName: 'Ada Lovelace',
  email: 'ada@example.com',
  emailVerified: true,
  phoneVerified: false,
  identityVerified: true,
);

/// Email + phone are done; only identity verification is outstanding.
const UserProfile _identityUnverified = UserProfile(
  fullName: 'Ada Lovelace',
  email: 'ada@example.com',
  emailVerified: true,
  phoneVerified: true,
  identityVerified: false,
);

const WalletBalance _balance = WalletBalance(
  balance: '125000.50',
  currency: 'NGN',
);

HomeTransaction _txn({
  String id = 'txn_1',
  HomeTransactionType type = HomeTransactionType.deposit,
  HomeTransactionStatus status = HomeTransactionStatus.success,
  HomeApprovalStatus approvalStatus = HomeApprovalStatus.approved,
  String? description,
  String amount = '5000.00',
}) => HomeTransaction(
  id: id,
  type: type,
  status: status,
  approvalStatus: approvalStatus,
  amount: amount,
  currency: 'NGN',
  createdAt: DateTime.utc(2026, 1, 5, 10),
  description: description,
);

void main() {
  late _MockHomeRepository repository;
  late _MockLoggingService log;
  late HomeCubit cubit;
  late _RecordingApiClient apiClient;
  late FakePushService pushService;
  late GoRouter router;

  setUp(() {
    repository = _MockHomeRepository();
    log = _MockLoggingService();
    apiClient = _RecordingApiClient();
    pushService = FakePushService();

    when(() => log.error(any(), any(), any())).thenReturn(null);
    when(repository.wallet).thenAnswer((_) async => _balance);
    when(repository.profile).thenAnswer((_) async => _verified);
    when(repository.recentTransactions).thenAnswer(
      (_) async => <HomeTransaction>[_txn(description: 'Airtime purchase')],
    );
    when(repository.cardSpend).thenAnswer(
      (_) async => const CardSpend(spent: '8000.00', limit: '50000.00'),
    );

    cubit = HomeCubit(repository, log);
    getIt.registerSingleton<ApiClient>(apiClient);
    getIt.registerLazySingleton<UiFeedbackService>(UiFeedbackService.new);
    getIt.registerLazySingleton<PushService>(() => pushService);
    addTearDown(() async {
      await cubit.close();
      await getIt.reset();
    });
  });

  testWidgets(
    'Home waits with skeletons, then starts fetching when session checks finish',
    (tester) async {
      mockImageAssets(tester);
      final session = _MockSessionCubit();
      final changes = StreamController<SessionState>.broadcast(sync: true);
      addTearDown(changes.close);
      final auth = AuthSessionData(
        accessToken: 'access',
        refreshToken: 'refresh',
        expiry: DateTime.now().add(const Duration(hours: 1)),
      );
      SessionState state = SessionState.authenticated(
        session: auth,
        isRestoredSession: false,
        passcodeUnlocked: true,
      );
      when(() => session.state).thenAnswer((_) => state);
      when(() => session.stream).thenAnswer((_) => changes.stream);
      getIt.registerSingleton<HomeCubit>(cubit);
      await tester.pumpWidget(
        BlocProvider<SessionCubit>.value(
          value: session,
          child: MaterialApp(
            theme: BondeTheme.dark(),
            home: const SessionHomeScreen(),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(SkeletonBox), findsWidgets);
      verifyNever(repository.wallet);
      verifyNever(repository.profile);
      state = SessionState.authenticated(
        session: auth,
        isRestoredSession: false,
        passcodeUnlocked: true,
        passcodeSet: true,
        user: const AuthUserData(
          id: 'ada',
          email: 'ada@example.com',
          isEmailVerified: true,
        ),
      );
      changes.add(state);
      await tester.pumpAndSettle();
      expect(find.byType(SkeletonBox), findsNothing);
      expect(find.textContaining('Ada'), findsWidgets);
      verify(repository.wallet).called(1);
    },
  );

  /// Pumps the real [HomeScreen] (so its `BlocProvider` wiring is exercised)
  /// inside a router whose destinations can be asserted on.
  ///
  /// Defaults to Bonde's design size; pass [size] for overflow checks.
  Future<void> pumpHome(
    WidgetTester tester, {
    Size size = BondeMetrics.designSize,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    mockImageAssets(tester);
    router = GoRouter(
      initialLocation: AppRoutes.home,
      routes: <RouteBase>[
        GoRoute(
          path: AppRoutes.home,
          builder: (_, _) => HomeScreen(cubit: cubit),
        ),
        GoRoute(
          path: AppRoutes.chat,
          builder: (_, state) => _Destination(
            state.extra is String
                ? 'Chat: ${state.extra}'
                : state.extra is ChatEntryAction
                ? 'Chat action: ${(state.extra as ChatEntryAction).name}'
                : 'Chat welcome',
          ),
        ),
        GoRoute(
          path: AppRoutes.wallet,
          builder: (_, _) => const _Destination('Wallet'),
        ),
        GoRoute(
          path: AppRoutes.cards,
          builder: (_, _) => const _Destination('Cards'),
        ),
        GoRoute(
          path: AppRoutes.transactions,
          builder: (_, _) => const _Destination('Transactions'),
        ),
        GoRoute(
          path: AppRoutes.notifications,
          builder: (_, _) => const _Destination('Notifications'),
        ),
        GoRoute(
          path: AppRoutes.notificationPermission,
          builder: (_, _) => const NotificationPermissionScreen(),
        ),
        GoRoute(
          path: AppRoutes.fundWallet,
          builder: (_, _) => const _Destination('Fund Wallet'),
        ),
        GoRoute(
          path: AppRoutes.createCard,
          builder: (_, _) => const _Destination('Create Card'),
        ),
        GoRoute(
          path: AppRoutes.approvals,
          builder: (_, _) => const _Destination('Approvals'),
        ),
        GoRoute(
          path: AppRoutes.transactionDetail,
          builder: (_, _) => const _Destination('Transaction detail'),
        ),
        GoRoute(
          path: AppRoutes.phoneVerification,
          builder: (_, _) => const _Destination('Phone Verification'),
        ),
        GoRoute(
          path: AppRoutes.kycVerification,
          builder: (_, _) => const _Destination('Identity verification'),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      MaterialApp.router(
        theme: BondeTheme.dark(),
        scaffoldMessengerKey: AppGlobals.scaffoldMessengerKey,
        routerConfig: router,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets(
    'Home refreshes the wallet after returning from an external deposit',
    (tester) async {
      await pumpHome(tester);
      await tester.pumpAndSettle();
      expect(find.text('₦125,000.50'), findsOneWidget);
      when(repository.wallet).thenAnswer(
        (_) async => const WalletBalance(balance: '135000.50', currency: 'NGN'),
      );
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pumpAndSettle();
      expect(find.text('₦135,000.50'), findsOneWidget);
      expect(find.text('₦125,000.50'), findsNothing);
    },
  );

  testWidgets('a partial load displays a stale-information notice', (
    tester,
  ) async {
    when(repository.wallet).thenThrow(
      const ApiFailure(kind: FailureKind.network, message: 'offline'),
    );
    await pumpHome(tester);
    await tester.pumpAndSettle();

    expect(
      find.text('Some information may be out of date. Pull down to refresh.'),
      findsOneWidget,
    );
    expect(find.text('Total Balance'), findsOneWidget);
  });

  testWidgets('notification bell updates when unread notifications change', (
    tester,
  ) async {
    final notificationsRepo = _MockNotificationsRepository();
    var total = 1;
    when(
      () =>
          notificationsRepo.list(page: 1, pageSize: 1, filter: 'status:UNREAD'),
    ).thenAnswer(
      (_) async => PaginatedResponse<NotificationItem>(
        items: const [],
        total: total,
        page: 1,
        pageSize: 1,
        totalPages: total,
      ),
    );
    final notifications = NotificationCubit(notificationsRepo, log);
    getIt.registerSingleton<NotificationCubit>(notifications);
    addTearDown(notifications.close);
    await pumpHome(tester);
    Badge badge() => tester.widget<Badge>(
      find.byKey(const ValueKey('notification-unread-indicator')),
    );
    expect(badge().isLabelVisible, isTrue);
    total = 0;
    await notifications.refreshUnread();
    await tester.pumpAndSettle();
    expect(badge().isLabelVisible, isFalse);
    total = 1;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(badge().isLabelVisible, isTrue);
  });

  testWidgets('the home chat component opens the chat welcome screen', (
    tester,
  ) async {
    await pumpHome(tester);
    await tester.ensureVisible(find.text('Talk to Bonde'));
    await tester.tap(find.text('Talk to Bonde'));
    await tester.pumpAndSettle();
    expect(find.text('Chat welcome'), findsOneWidget);
  });
  for (final entry in [
    ('Add content', ChatEntryAction.attachment),
    ('Voice input', ChatEntryAction.voice),
  ]) {
    testWidgets('Home ${entry.$1} opens its matching chat action', (
      tester,
    ) async {
      await pumpHome(tester);
      final button = entry.$2 == ChatEntryAction.voice
          ? find.byTooltip(entry.$1)
          : find.bySemanticsLabel(entry.$1);
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(find.text('Chat action: ${entry.$2.name}'), findsOneWidget);
    });
  }
  testWidgets(
    'sending from the home composer carries the initial query into chat',
    (tester) async {
      await pumpHome(tester);
      final input = find.byType(TextField);
      await tester.ensureVisible(input);
      await tester.enterText(input, 'Find headphones');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.text('Chat: Find headphones'), findsOneWidget);
    },
  );
  testWidgets('greets the user and shows the balance and recent activity', (
    tester,
  ) async {
    await pumpHome(tester);

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Ada'), findsOneWidget);
    expect(find.text('Total Balance'), findsOneWidget);
    expect(find.textContaining('125,000'), findsOneWidget);
    expect(find.text('Recent transaction'), findsOneWidget);
    expect(find.text('Airtime purchase'), findsOneWidget);
  });

  testWidgets('renders every quick action', (tester) async {
    await pumpHome(tester);

    for (final label in <String>[
      'Fund Wallet',
      'Create Card',
      'Approvals',
      'Activity',
    ]) {
      expect(find.text(label), findsOneWidget, reason: 'missing $label');
    }
  });

  testWidgets('the label sits outside the icon tile', (tester) async {
    await pumpHome(tester);

    final label = tester.getRect(find.text('Fund Wallet'));
    final tile = tester.getRect(
      find
          .ancestor(
            of: find.byType(Image).first,
            matching: find.byType(Material),
          )
          .first,
    );

    // The tile is only ever the icon's background; a label rendered inside it
    // was what produced the wide, ragged row.
    expect(label.top, greaterThanOrEqualTo(tile.bottom));
  });

  testWidgets('tiles match the notification tile scale', (tester) async {
    await pumpHome(tester);

    final tile = tester.getRect(
      find
          .ancestor(
            of: find.byType(Image).first,
            matching: find.byType(Material),
          )
          .first,
    );

    // The notification and action tiles share the compact 42dp baseline; a
    // mismatch is what made the quick actions read as a different control.
    expect(tile.size.width, closeTo(37.8, 0.5));
    expect(tile.size.height, closeTo(37.8, 0.5));
    expect(
      tile.width,
      closeTo(tile.height, 0.01),
      reason: 'tile should stay square',
    );
  });

  testWidgets('a quick action navigates to its placeholder route', (
    tester,
  ) async {
    await pumpHome(tester);

    await tester.tap(find.text('Fund Wallet'));
    await tester.pumpAndSettle();

    // The placeholder's own body proves the route resolved.
    expect(find.byType(_Destination), findsOneWidget);
  });

  testWidgets('the bell goes straight to notifications when permitted', (
    tester,
  ) async {
    await pumpHome(tester);

    await tester.tap(find.byIcon(Icons.notifications_none_rounded));
    await tester.pumpAndSettle();

    expect(find.text('Notifications'), findsOneWidget);
    expect(find.byType(NotificationPermissionScreen), findsNothing);
  });

  testWidgets('the bell opens the pre-prompt when notifications are off', (
    tester,
  ) async {
    pushService.notificationsEnabled = false;

    await pumpHome(tester);
    await tester.tap(find.byIcon(Icons.notifications_none_rounded));
    await tester.pumpAndSettle();

    expect(find.byType(NotificationPermissionScreen), findsOneWidget);
    expect(find.text('Stay in the loop'), findsOneWidget);
  });

  testWidgets('hides the verification banner once email is verified', (
    tester,
  ) async {
    await pumpHome(tester);

    expect(find.byType(HomeVerifyBanner), findsNothing);
  });

  testWidgets('shows the verification banner when email is unverified', (
    tester,
  ) async {
    when(repository.profile).thenAnswer((_) async => _unverified);

    await pumpHome(tester);

    expect(find.byType(HomeVerifyBanner), findsOneWidget);
    expect(find.text('Complete your verification'), findsOneWidget);
  });

  testWidgets('Verify posts the profile email and shows success feedback', (
    tester,
  ) async {
    when(repository.profile).thenAnswer((_) async => _unverified);

    await pumpHome(tester);
    await tester.tap(find.text('Verify'));
    await tester.pumpAndSettle();

    expect(apiClient.postedPaths, hasLength(1));
    expect(apiClient.postedBodies.single['email'], 'ada@example.com');
    expect(
      find.textContaining('Verification link sent to ada@example.com'),
      findsOneWidget,
    );
  });

  testWidgets('surfaces an API error when verification resend fails', (
    tester,
  ) async {
    when(repository.profile).thenAnswer((_) async => _unverified);
    apiClient.nextError = const ApiFailure(
      kind: FailureKind.network,
      message: 'Too many attempts. Try again later.',
    );

    await pumpHome(tester);
    await tester.tap(find.text('Verify'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Too many attempts'), findsOneWidget);
  });

  group('phone verification banner', () {
    testWidgets('is absent once the phone is verified', (tester) async {
      when(repository.profile).thenAnswer((_) async => _verified);

      await pumpHome(tester);

      expect(find.byType(PhoneVerificationBanner), findsNothing);
    });

    testWidgets('shows when the phone is unverified', (tester) async {
      when(repository.profile).thenAnswer((_) async => _phoneUnverified);

      await pumpHome(tester);

      expect(find.byType(PhoneVerificationBanner), findsOneWidget);
      expect(find.text('Complete phone verification'), findsOneWidget);
    });

    testWidgets('sits above the quick actions', (tester) async {
      when(repository.profile).thenAnswer((_) async => _phoneUnverified);

      await pumpHome(tester);

      final banner = tester.getTopLeft(find.byType(PhoneVerificationBanner));
      final actions = tester.getTopLeft(find.byType(HomeQuickActions));
      expect(
        banner.dy,
        lessThan(actions.dy),
        reason: 'banner should be rendered above the quick-action tiles',
      );
    });

    testWidgets('uses the biometrics security asset for its icon', (
      tester,
    ) async {
      when(repository.profile).thenAnswer((_) async => _phoneUnverified);

      await pumpHome(tester);

      final image = tester.widget<Image>(find.byType(Image).first);
      expect(
        (image.image as AssetImage).assetName,
        'assets/icons/biometrics/security.png',
      );
    });

    testWidgets('Verify opens the phone verification flow', (tester) async {
      when(repository.profile).thenAnswer((_) async => _phoneUnverified);

      await pumpHome(tester);
      await tester.tap(
        find.descendant(
          of: find.byType(PhoneVerificationBanner),
          matching: find.text('Verify'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Phone Verification'), findsOneWidget);
    });

    // Skipping or cancelling leaves the phone unverified, so the banner is
    // rebuilt on the next visit. There is no dismissal to remember.
    testWidgets('comes back after the user skips verification', (tester) async {
      when(repository.profile).thenAnswer((_) async => _phoneUnverified);

      await pumpHome(tester);
      expect(find.byType(PhoneVerificationBanner), findsOneWidget);

      // Leave home entirely and rebuild it, as a fresh visit would.
      await tester.pumpWidget(const SizedBox.shrink());
      await pumpHome(tester);

      expect(find.byType(PhoneVerificationBanner), findsOneWidget);
    });

    testWidgets('is not shown alongside the email banner twice over', (
      tester,
    ) async {
      // Both outstanding: the two nudges are independent and both shown.
      when(repository.profile).thenAnswer(
        (_) async => const UserProfile(
          fullName: 'Ada Lovelace',
          email: 'ada@example.com',
          emailVerified: false,
          phoneVerified: false,
        ),
      );

      await pumpHome(tester);

      expect(find.byType(HomeVerifyBanner), findsOneWidget);
      expect(find.byType(PhoneVerificationBanner), findsOneWidget);
    });
  });

  group('identity verification banner', () {
    testWidgets('is absent once the identity is verified', (tester) async {
      when(repository.profile).thenAnswer((_) async => _verified);

      await pumpHome(tester);

      expect(find.byType(KycBanner), findsNothing);
    });

    testWidgets('shows when the identity is unverified', (tester) async {
      when(repository.profile).thenAnswer((_) async => _identityUnverified);

      await pumpHome(tester);

      expect(find.byType(KycBanner), findsOneWidget);
      expect(find.text('Verify your identity'), findsOneWidget);
    });

    testWidgets('Verify opens the identity verification flow', (tester) async {
      when(repository.profile).thenAnswer((_) async => _identityUnverified);

      await pumpHome(tester);
      await tester.tap(
        find.descendant(
          of: find.byType(KycBanner),
          matching: find.text('Verify'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Identity verification'), findsOneWidget);
    });
  });

  testWidgets('the insight card states the card spend roll-up', (tester) async {
    await pumpHome(tester);

    expect(find.text('Bonde Insight'), findsOneWidget);
    expect(find.textContaining('Card purchases this month:'), findsOneWidget);
    expect(find.textContaining('Active monthly card budgets:'), findsOneWidget);
  });

  testWidgets('falls back to honest copy when no card limit exists', (
    tester,
  ) async {
    when(repository.cardSpend).thenAnswer((_) async => CardSpend.none);

    await pumpHome(tester);

    expect(
      find.textContaining('Set a card budget to manage monthly spending.'),
      findsOneWidget,
    );
  });

  testWidgets('transaction badges reflect status and approval', (tester) async {
    when(repository.recentTransactions).thenAnswer(
      (_) async => <HomeTransaction>[
        _txn(
          id: 'ok',
          description: 'Salary',
          type: HomeTransactionType.deposit,
        ),
        _txn(
          id: 'pending',
          description: 'Transfer out',
          type: HomeTransactionType.transfer,
          status: HomeTransactionStatus.pending,
          approvalStatus: HomeApprovalStatus.pending,
        ),
        _txn(
          id: 'failed',
          description: 'Betting',
          type: HomeTransactionType.payment,
          status: HomeTransactionStatus.fail,
        ),
        _txn(
          id: 'declined',
          description: 'Card purchase',
          type: HomeTransactionType.payment,
          approvalStatus: HomeApprovalStatus.declined,
        ),
      ],
    );

    await pumpHome(tester);

    expect(find.byType(BondeTransactionCard), findsNWidgets(4));
    expect(find.byType(BondeTransactionTile), findsNWidgets(4));
    expect(find.text('Pending'), findsOneWidget);
    expect(find.text('Failed'), findsOneWidget);
    expect(find.text('Declined'), findsOneWidget);
    // Home uses the same settled-status badge as the transaction list.
    expect(find.text('Successful'), findsOneWidget);
  });

  testWidgets('an empty feed renders the empty state, not an error', (
    tester,
  ) async {
    when(
      repository.recentTransactions,
    ).thenAnswer((_) async => <HomeTransaction>[]);

    await pumpHome(tester);

    expect(find.text('No transactions yet'), findsOneWidget);
    expect(find.text('Could not load your home feed.'), findsNothing);
  });

  testWidgets('a failing section degrades without blanking the screen', (
    tester,
  ) async {
    when(repository.profile).thenThrow(
      const ApiFailure(kind: FailureKind.network, message: 'offline'),
    );

    await pumpHome(tester);

    // Balance and activity survive; the greeting falls back to a neutral word.
    expect(find.text('there'), findsOneWidget);
    expect(find.textContaining('125,000'), findsOneWidget);
    expect(find.text('Airtime purchase'), findsOneWidget);
  });

  testWidgets('shows an error view with retry when everything fails', (
    tester,
  ) async {
    const failure = ApiFailure(kind: FailureKind.server, message: 'down');
    when(repository.wallet).thenThrow(failure);
    when(repository.profile).thenThrow(failure);
    when(repository.recentTransactions).thenThrow(failure);
    when(repository.cardSpend).thenThrow(failure);

    await pumpHome(tester);

    expect(find.text('Could not load your home feed.'), findsOneWidget);

    // Retry re-runs the load and the screen recovers.
    when(repository.wallet).thenAnswer((_) async => _balance);
    when(repository.profile).thenAnswer((_) async => _verified);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(find.text('Ada'), findsOneWidget);
  });

  testWidgets('tapping a transaction opens its detail route', (tester) async {
    await pumpHome(tester);

    // The feed sits below the fold on the design-size surface.
    await tester.ensureVisible(find.text('Airtime purchase'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Airtime purchase'));
    await tester.pumpAndSettle();

    expect(find.byType(_Destination), findsOneWidget);
    expect(find.text('Transaction detail'), findsOneWidget);
  });

  testWidgets('pull to refresh reloads the feed', (tester) async {
    await pumpHome(tester);

    when(
      repository.recentTransactions,
    ).thenAnswer((_) async => <HomeTransaction>[_txn(description: 'Rent')]);

    // Drive the indicator through its own callback: the gesture is a
    // Scrollable behaviour, the wiring is what this screen owns.
    final RefreshIndicator indicator = tester.widget<RefreshIndicator>(
      find.byType(RefreshIndicator),
    );
    await indicator.onRefresh();
    await tester.pumpAndSettle();

    expect(find.text('Rent'), findsOneWidget);
  });

  testWidgets('the feed is wrapped in a RefreshIndicator', (tester) async {
    await pumpHome(tester);

    expect(find.byType(RefreshIndicator), findsOneWidget);
    expect(find.byType(SingleChildScrollView), findsOneWidget);
  });
  testWidgets('renders without overflow on a small phone', (tester) async {
    when(repository.recentTransactions).thenAnswer(
      (_) async => <HomeTransaction>[
        _txn(
          description: 'A very long merchant descriptor that would overflow',
        ),
      ],
    );

    await pumpHome(tester, size: const Size(320, 568));

    expect(tester.takeException(), isNull);
    expect(find.text('Ada'), findsOneWidget);
  });

  testWidgets('renders without overflow on a tablet', (tester) async {
    await pumpHome(tester, size: const Size(768, 1024));

    expect(tester.takeException(), isNull);
    expect(find.text('Ada'), findsOneWidget);
  });
}

class _Destination extends StatelessWidget {
  const _Destination(this.label);

  final String label;

  @override
  Widget build(BuildContext context) =>
      Scaffold(body: Center(child: Text(label)));
}
