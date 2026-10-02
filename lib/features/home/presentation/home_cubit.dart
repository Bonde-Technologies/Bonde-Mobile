import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/services/logging_service.dart';
import 'package:bonde/features/home/data/home_models.dart';
import 'package:bonde/features/home/data/home_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

/// Home screen state.
///
/// [HomeLoaded] holds every section independently nullable: one failing
/// endpoint must not blank the whole screen, so a section that failed to load
/// simply stays null while the others render.
sealed class HomeState {
  const HomeState();
}

class HomeInitial extends HomeState {
  const HomeInitial();
}

class HomeLoading extends HomeState {
  const HomeLoading();
}

class HomeLoaded extends HomeState {
  const HomeLoaded({
    this.profile,
    this.balance,
    this.transactions = const <HomeTransaction>[],
    this.cardSpend = CardSpend.none,
    this.isRefreshing = false,
    this.error,
  });

  final UserProfile? profile;
  final WalletBalance? balance;
  final List<HomeTransaction> transactions;

  /// Null until the card roll-up resolves; the insight card needs it to say
  /// anything concrete.
  final CardSpend? cardSpend;

  /// True while a pull-to-refresh runs over data already on screen.
  final bool isRefreshing;

  /// Transient refresh error surfaced inline, preserving existing data.
  final String? error;

  bool get hasTransactions => transactions.isNotEmpty;

  HomeLoaded copyWith({
    UserProfile? profile,
    WalletBalance? balance,
    List<HomeTransaction>? transactions,
    CardSpend? cardSpend,
    bool? isRefreshing,
    String? error,
    bool clearError = false,
  }) => HomeLoaded(
    profile: profile ?? this.profile,
    balance: balance ?? this.balance,
    transactions: transactions ?? this.transactions,
    cardSpend: cardSpend ?? this.cardSpend,
    isRefreshing: isRefreshing ?? this.isRefreshing,
    error: clearError ? null : error ?? this.error,
  );
}

class HomeFailure extends HomeState {
  const HomeFailure(this.failure);

  final ApiFailure failure;
}

/// Drives the home screen: wallet balance, profile, recent activity and the
/// card spend roll-up.
///
/// The four reads fan out concurrently and each is isolated, so a 404 wallet
/// or a failing cards call degrades one card rather than the screen.
@LazySingleton()
class HomeCubit extends Cubit<HomeState> {
  HomeCubit(this._repository, this._log) : super(const HomeInitial());

  final HomeRepository _repository;
  final LoggingService _log;

  HomeLoaded? get _current {
    final state = this.state;
    return state is HomeLoaded ? state : null;
  }

  Future<void> load() async {
    if (_current == null) emit(const HomeLoading());
    await _fetch();
  }

  /// Pull-to-refresh. Keeps the current data on screen while it runs.
  Future<void> refresh() async {
    final current = _current;
    if (current == null) return load();
    emit(current.copyWith(isRefreshing: true, clearError: true));
    await _fetch();
  }

  Future<void> _fetch() async {
    final results = await Future.wait(<Future<Object?>>[
      _guard('wallet', _repository.wallet),
      _guard('profile', _repository.profile),
      _guard('transactions', _repository.recentTransactions),
      _guard('cardSpend', _repository.cardSpend),
    ]);

    final loaded = _current;
    if (isClosed) return;

    // A completely empty result set means every call failed on a first load —
    // surface the error rather than an empty screen.
    if (loaded == null && results.every((Object? r) => r == null)) {
      emit(
        const HomeFailure(
          ApiFailure(
            kind: FailureKind.server,
            message: 'Could not load your home feed.',
          ),
        ),
      );
      return;
    }

    emit(
      HomeLoaded(
        // Order must match the Future.wait above: wallet, profile,
        // transactions, cardSpend.
        balance: _cast<WalletBalance>(results[0]) ?? loaded?.balance,
        profile: _cast<UserProfile>(results[1]) ?? loaded?.profile,
        transactions:
            _cast<List<HomeTransaction>>(results[2]) ??
            loaded?.transactions ??
            const <HomeTransaction>[],
        cardSpend: _cast<CardSpend>(results[3]) ?? loaded?.cardSpend,
        isRefreshing: false,
        error: loaded?.error,
      ),
    );
  }

  /// Runs [call], swallowing any error so one dead endpoint cannot take the
  /// screen down with it — the section just stays empty and its logs are kept.
  Future<Object?> _guard<T>(String label, Future<T> Function() call) async {
    try {
      return await call();
    } on ApiFailure catch (failure, stackTrace) {
      _log.error('[home] $label failed', failure, stackTrace);
      return null;
    } catch (error, stackTrace) {
      // An unexpected error here would fail the whole Future.wait and strand
      // the screen on its skeleton, so it is isolated like an ApiFailure.
      _log.error('[home] $label failed unexpectedly', error, stackTrace);
      return null;
    }
  }

  T? _cast<T>(Object? value) => value is T ? value : null;
}
