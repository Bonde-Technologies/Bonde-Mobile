import 'dart:async';

import 'package:bonde/core/constants/endpoints.dart';
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/models/session_state.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/notifications/push_service.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/core/utils/date_helpers.dart';
import 'package:bonde/core/utils/money_formatter.dart';
import 'package:bonde/core/utils/responsive.dart';
import 'package:bonde/core/widgets/bonde_insight_overlay.dart';
import 'package:bonde/core/widgets/bonde_refreshable.dart';
import 'package:bonde/core/widgets/bonde_scaffold.dart';
import 'package:bonde/core/widgets/bonde_snackbar.dart';
import 'package:bonde/core/widgets/bonde_transaction_card.dart';
import 'package:bonde/core/widgets/bonde_transaction_tile.dart';
import 'package:bonde/core/widgets/empty_state.dart';
import 'package:bonde/core/widgets/error_view.dart';
import 'package:bonde/core/widgets/skeleton.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/home/data/home_models.dart';
import 'package:bonde/features/home/presentation/widgets/home_balance_card.dart';
import 'package:bonde/features/home/presentation/widgets/home_quick_actions.dart';
import 'section_header_before.dart';
import 'package:bonde/features/home/presentation/widgets/home_top_bar.dart';
import 'package:bonde/features/home/presentation/widgets/home_verify_banner.dart';
import 'package:bonde/features/home/presentation/widgets/kyc_banner.dart';
import 'package:bonde/features/home/presentation/widgets/phone_verification_banner.dart';
import 'package:bonde/features/home/presentation/widgets/verification_banner_carousel.dart';
import 'package:bonde/features/notifications/notification_cubit.dart';
import 'package:bonde/features/wallet/data/wallet_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:bonde/features/home/presentation/home_action_owner.dart';
import 'package:bonde/features/home/presentation/home_cubit.dart';

/// Home owns the waiting UI while session checks resolve. Dashboard reads and
/// cached account data are only exposed after the existing gates are satisfied.
class SessionHomeScreen extends StatelessWidget {
  const SessionHomeScreen({super.key});

  @override
  Widget build(BuildContext context) => BlocBuilder<SessionCubit, SessionState>(
    builder: (context, state) {
      if (state is! SessionAuthenticated ||
          state.passcodeSet != true ||
          state.user?.isEmailVerified != true ||
          (state.isRestoredSession && !state.passcodeUnlocked)) {
        return const BondeScaffold(showBack: false, body: _HomeSkeleton());
      }
      return HomeScreen(
        key: ValueKey(
          '${state.user!.id}:${context.read<SessionCubit>().enrollmentRevision}',
        ),
        accountId: state.user!.id,
      );
    },
  );
}

/// Bonde home: balance, verification nudge, quick actions, the Bonde Insight
/// + chat card, and the most recent transactions.
///
/// The backend has no dashboard aggregate, so [HomeCubit] fans out over four
/// endpoints and isolates each failure — a dead section degrades to a neutral
/// card instead of blanking the screen.
///
/// Follows the `VerifyEmailScreen` pattern: pass [cubit] to supply one, or leave
/// it null to have the screen resolve (and own) a `getIt` instance.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.cubit, this.accountId});

  final HomeCubit? cubit;
  final String? accountId;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final HomeCubit _cubit;
  StreamSubscription<SessionState>? _sessionChanges;

  @override
  void initState() {
    super.initState();
    _cubit = widget.cubit ?? getIt<HomeCubit>();
    _cubit.load(accountId: widget.accountId);
    if (widget.accountId != null) {
      final session = context.read<SessionCubit>();
      final revision = session.enrollmentRevision;
      _sessionChanges = session.stream.listen((state) {
        if (session.enrollmentRevision != revision ||
            state is! SessionAuthenticated ||
            state.user?.id != widget.accountId ||
            state.user?.isEmailVerified != true ||
            state.passcodeSet != true ||
            (state.isRestoredSession && !state.passcodeUnlocked)) {
          _cubit.detach(accountId: widget.accountId);
        }
      });
    }
    walletRevision.addListener(_refresh);
  }

  void _refresh() => unawaited(_cubit.refresh());

  @override
  void dispose() {
    walletRevision.removeListener(_refresh);
    _sessionChanges?.cancel();
    _cubit.detach(accountId: widget.accountId);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      BlocProvider<HomeCubit>.value(value: _cubit, child: const _HomeView());
}

class _HomeView extends StatelessWidget {
  const _HomeView();

  @override
  Widget build(BuildContext context) => BondeScaffold(
    showBack: false,
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: BlocBuilder<HomeCubit, HomeState>(
          builder: (context, state) => switch (state) {
            HomeInitial() || HomeLoading() => const _HomeSkeleton(),
            HomeFailure(:final failure) => BondeRefreshable(
              onRefresh: () => context.read<HomeCubit>().refresh(),
              child: ErrorView(
                message: failure.message,
                onRetry: () => context.read<HomeCubit>().refresh(),
              ),
            ),
            HomeLoaded() => _HomeContent(state: state),
          },
        ),
      ),
    ),
  );
}

class _HomeContent extends StatefulWidget {
  const _HomeContent({required this.state});

  final HomeLoaded state;

  @override
  State<_HomeContent> createState() => _HomeContentState();
}

class _HomeContentState extends State<_HomeContent>
    with WidgetsBindingObserver {
  bool _isVerifying = false;
  NotificationCubit? _notifications;
  HomeActionOwner? _headerIntent;

  @override
  void initState() {
    super.initState();
    if (getIt.isRegistered<NotificationCubit>()) {
      _notifications = getIt<NotificationCubit>();
      _notifications!.hasUnread.addListener(_unreadChanged);
      unawaited(_notifications!.refreshUnread());
    }
    WidgetsBinding.instance.addObserver(this);
  }

  void _unreadChanged() {
    if (mounted) setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_refresh());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _headerIntent?.dispose();
    _notifications?.hasUnread.removeListener(_unreadChanged);
    super.dispose();
  }

  Future<void> _refresh() async {
    await Future.wait([
      context.read<HomeCubit>().refresh(),
      if (_notifications != null) _notifications!.refreshUnread(),
    ]);
  }

  HomeActionOwner? _beginAction() {
    if (!mounted || (_headerIntent?.owned ?? false)) return null;
    _headerIntent?.dispose();
    final owner = _headerIntent = HomeActionOwner(context);
    if (!owner.active) {
      owner.dispose();
      return null;
    }
    return owner;
  }

  Future<void> _openPage(String route) async {
    final owner = _beginAction();
    if (owner == null) return;
    try {
      await owner.navigate(() => context.push<Object?>(route));
      if (mounted && owner.active) await context.read<HomeCubit>().refresh();
    } finally {
      owner.dispose();
    }
  }

  void _openTab(String route) {
    final owner = _beginAction();
    if (owner == null) return;
    try {
      if (owner.active) context.go(route);
    } finally {
      // Hold this intent through the frame that applies the tab change.
      WidgetsBinding.instance.addPostFrameCallback((_) => owner.dispose());
      WidgetsBinding.instance.scheduleFrame();
    }
  }

  /// `POST /auth/resend-verification-otp` always answers "sent" and is rate
  /// limited, so the button is single-shot and disabled while in flight.
  Future<void> _resendVerification(String email) async {
    if (_isVerifying) return;
    final owner = _beginAction();
    if (owner == null) return;
    setState(() => _isVerifying = true);
    try {
      await getIt<ApiClient>().post<void>(
        Endpoints.authResendVerificationOtp,
        data: <String, dynamic>{'email': email},
        cancelToken: owner.cancel,
      );
      if (!mounted || !owner.active) return;
      getIt<UiFeedbackService>().showSnackBar(
        'Verification code sent to $email',
        type: FeedbackType.success,
      );
    } on ApiFailure catch (failure) {
      if (!mounted || !owner.active) return;
      getIt<UiFeedbackService>().showSnackBar(
        failure.message,
        type: FeedbackType.error,
      );
    } finally {
      owner.dispose();
      if (mounted) setState(() => _isVerifying = false);
    }
  }

  /// Bell tap. Notifications off → the permission pre-prompt first; the login
  /// auto-request already ran (see `PushSessionSync.start`), so a granted user
  /// goes straight to the list and only a denied/disabled one meets the prompt.
  Future<void> _openNotifications() async {
    final owner = _beginAction();
    if (owner == null) return;
    try {
      bool enabled;
      try {
        enabled = await getIt<PushService>().checkPermission();
      } catch (_) {
        enabled = false;
      }
      if (!mounted || !owner.active) return;
      await owner.navigate(
        () => context.push<Object?>(
          enabled ? AppRoutes.notifications : AppRoutes.notificationPermission,
        ),
      );
      if (mounted && owner.active) await _notifications?.refreshUnread();
    } finally {
      owner.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final HomeLoaded state = widget.state;
    final UserProfile? profile = state.profile;
    final CardSpend? spend = state.cardSpend;

    return BondeRefreshable(
      onRefresh: _refresh,
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: context.dsH(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          HomeTopBar(
            hasUnreadNotifications: _notifications?.hasUnread.value ?? false,
            firstName: profile?.firstName ?? 'there',
            initials: profile?.initials ?? '?',
            avatarUrl: profile?.avatarUrl,
            onNotificationsTap: _openNotifications,
            onProfileTap: () => _openPage(AppRoutes.profile),
          ),
          const SizedBox(height: 24),
          if (state.error case final message?) ...[
            Semantics(
              liveRegion: true,
              child: Padding(
                padding: EdgeInsets.only(bottom: context.dsH(16)),
                child: Text(
                  message,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            ),
          ],
          HomeBalanceCard(
            balance: state.balance == null
                ? '—'
                : MoneyFormatter.format(
                    state.balance!.balance,
                    prefix: _symbolFor(state.balance!.currency),
                  ),
            active:
                state.balance?.isActive == true &&
                !RegExp(r'^-?0+(?:\.0+)?$').hasMatch(state.balance!.balance),
          ),
          if (profile != null && !profile.emailVerified) ...<Widget>[
            SizedBox(height: context.dsH(16)),
            HomeVerifyBanner(
              isLoading: _isVerifying,
              onAction: () => _resendVerification(profile.email),
            ),
          ],
          if (profile != null &&
              (!profile.phoneVerified ||
                  !profile.identityVerified)) ...<Widget>[
            const SizedBox(height: 16),
            VerificationBannerCarousel(
              banners: <Widget>[
                if (!profile.phoneVerified)
                  PhoneVerificationBanner(
                    isPhoneVerified: profile.phoneVerified,
                    onVerifyPressed: () =>
                        _openPage(AppRoutes.phoneVerification),
                    onSkipPressed: () {},
                    onCancelPressed: () {},
                  ),
                if (!profile.identityVerified)
                  KycBanner(
                    onAction: () => _openPage(AppRoutes.kycVerification),
                  ),
              ],
            ),
          ],
          SizedBox(height: context.dsH(24)),
          HomeQuickActions(
            actions: <HomeQuickAction>[
              HomeQuickAction(
                label: 'Fund Wallet',
                iconAsset: 'assets/icons/home/fund_wallet.png',
                onTap: () => _openPage(AppRoutes.fundWallet),
              ),
              HomeQuickAction(
                label: 'Create Card',
                iconAsset: 'assets/icons/home/create_card.png',
                onTap: () => _openPage(AppRoutes.createCard),
              ),
              HomeQuickAction(
                label: 'Approvals',
                iconAsset: 'assets/icons/home/approvals.png',
                onTap: () => _openPage(AppRoutes.approvals),
              ),
              HomeQuickAction(
                label: 'Activity',
                iconAsset: 'assets/icons/home/activity.png',
                onTap: () => _openTab(AppRoutes.transactions),
              ),
            ],
          ),
          SizedBox(height: context.dsH(24)),
          BondeInsightOverlay(
            insightTitle: 'Bonde Insight',
            insightBody: _insightBody(spend),
            talkTitle: 'Talk to Bonde',
            talkSubtitle:
                'Ask about your finance, budget management, or subscriptions.',
            interactive: false,
          ),
          SizedBox(height: context.dsH(28)),
          _RecentTransactions(
            transactions: state.transactions,
            onViewAll: () => context.go(AppRoutes.transactions),
            onTransactionTap: (transaction) => context.push(
              AppRoutes.transactionDetail.withArg(transaction.id),
            ),
          ),
        ],
      ),
    );
  }

  /// Spending covers all cards; budgets cover only active budgeted cards.
  /// Keep these separate so unrelated purchases do not appear to exceed a cap.
  String _insightBody(CardSpend? spend) {
    if (spend == null) return 'Add a card to track your spending.';
    final purchases =
        'Card purchases this month: ${MoneyFormatter.format(spend.spent)}.';
    if (!spend.hasLimit) {
      return '$purchases Set a card budget to manage monthly spending.';
    }
    return '$purchases Active monthly card budgets: ${MoneyFormatter.format(spend.limit)}.';
  }
}

/// Naira is the only currency the backend can fund; anything else falls back
/// to the code so an unexpected currency is still legible.
String _symbolFor(String currency) =>
    currency.toUpperCase() == 'NGN' ? '₦' : '$currency ';

IconData _iconFor(HomeTransactionType type) => switch (type) {
  HomeTransactionType.deposit => Icons.south_west_rounded,
  HomeTransactionType.withdrawal => Icons.north_east_rounded,
  HomeTransactionType.payment => Icons.shopping_bag_outlined,
  HomeTransactionType.transfer => Icons.swap_horiz_rounded,
};

BondeTransactionStatus? _badgeFor(HomeTransaction transaction) {
  if (transaction.status == HomeTransactionStatus.fail) {
    return BondeTransactionStatus.failed;
  }
  if (transaction.approvalStatus == HomeApprovalStatus.declined) {
    return BondeTransactionStatus.declined;
  }
  if (!transaction.isSettled) return BondeTransactionStatus.pending;
  return BondeTransactionStatus.successful;
}

/// Recent transactions list on the home screen.
class _RecentTransactions extends StatelessWidget {
  const _RecentTransactions({
    required this.transactions,
    required this.onViewAll,
    required this.onTransactionTap,
  });

  final List<HomeTransaction> transactions;
  final VoidCallback onViewAll;
  final ValueChanged<HomeTransaction> onTransactionTap;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      HomeSectionHeader(
        title: 'Recent transaction',
        actionLabel: 'View all',
        onAction: onViewAll,
      ),
      SizedBox(height: context.dsH(16)),
      if (transactions.isNotEmpty)
        for (final HomeTransaction transaction in transactions)
          Padding(
            padding: EdgeInsets.only(bottom: context.dsH(10)),
            child: BondeTransactionCard(
              key: ValueKey<String>(transaction.id),
              title: transaction.title,
              subtitle:
                  '${DateHelpers.relative(transaction.createdAt)}, '
                  '${DateHelpers.time(transaction.createdAt)}',
              amount: MoneyFormatter.format(
                transaction.amount,
                prefix: _symbolFor(transaction.currency),
              ),
              leadingIcon: _iconFor(transaction.type),
              isPositive: transaction.isPositive,
              status: _badgeFor(transaction),
              onTap: () => onTransactionTap(transaction),
            ),
          )
      else
        _EmptyTransactions(),
    ],
  );
}

/// Shown when the feed is empty; deliberately distinct from an error state.
class _EmptyTransactions extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: EdgeInsets.symmetric(vertical: context.dsH(24)),
    decoration: BoxDecoration(
      color: Brand.surfaceContainer,
      borderRadius: BorderRadius.circular(context.dsR(16)),
    ),
    child: const EmptyState(
      icon: Icons.receipt_long_outlined,
      title: 'No transactions yet',
      subtitle: 'Your recent activity will appear here.',
    ),
  );
}

/// Placeholder shown while the four home endpoints are in flight.
class _HomeSkeleton extends StatelessWidget {
  const _HomeSkeleton();

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: EdgeInsets.symmetric(
      horizontal: context.dsW(20),
      vertical: context.dsH(12),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SkeletonBox(height: context.dsH(42), radius: context.dsR(21)),
        SizedBox(height: context.dsH(24)),
        SkeletonBox(height: context.dsH(120), radius: context.dsR(28)),
        SizedBox(height: context.dsH(24)),
        SkeletonBox(height: context.dsH(60), radius: context.dsR(16)),
        SizedBox(height: context.dsH(24)),
        SkeletonBox(height: context.dsH(180), radius: context.dsR(24)),
        SizedBox(height: context.dsH(28)),
        SkeletonBox(height: context.dsH(20), radius: context.dsR(8)),
        SizedBox(height: context.dsH(16)),
        for (int i = 0; i < 3; i++) ...<Widget>[
          const SkeletonListRow(),
          SizedBox(height: context.dsH(8)),
        ],
      ],
    ),
  );
}
