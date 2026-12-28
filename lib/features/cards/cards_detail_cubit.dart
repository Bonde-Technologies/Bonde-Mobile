import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/network/paginated_response.dart';
import 'package:bonde/core/services/logging_service.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'data/card_access.dart';
import 'data/card_models.dart';
import 'data/cards_repository.dart';

/// Card details state.
sealed class CardDetailState {
  const CardDetailState();
}

class CardDetailInitial extends CardDetailState {
  const CardDetailInitial();
}

class CardDetailLoading extends CardDetailState {
  const CardDetailLoading();
}

class CardDetailLoaded extends CardDetailState {
  const CardDetailLoaded({
    required this.card,
    required this.variant,
    required this.locks,
    required this.merchants,
    required this.categories,
    required this.history,
    required this.transactions,
    this.error,
    this.availability,
  });

  final CardDto card;

  /// Derived from the active [locks]; unchanged by lifecycle actions.
  final CardVariant variant;
  final List<CardLockDto> locks;
  final List<CardMerchantDto> merchants;
  final List<CardCategoryDto> categories;
  final List<CardHistoryDto> history;
  final List<CardTransaction> transactions;

  /// Transient action error preserved for inline retry messaging.
  final String? error;
  final CardAvailability? availability;

  CardDetailLoaded copyWith({
    CardDto? card,
    List<CardLockDto>? locks,
    List<CardMerchantDto>? merchants,
    List<CardCategoryDto>? categories,
    List<CardHistoryDto>? history,
    List<CardTransaction>? transactions,
    String? error,
    bool clearError = false,
  }) => CardDetailLoaded(
    card: card ?? this.card,
    variant: variant,
    locks: locks ?? this.locks,
    merchants: merchants ?? this.merchants,
    categories: categories ?? this.categories,
    history: history ?? this.history,
    transactions: transactions ?? this.transactions,
    error: clearError ? null : error ?? this.error,
    availability: availability,
  );
}

class CardDetailFailure extends CardDetailState {
  const CardDetailFailure(this.failure);

  final ApiFailure failure;
}

/// Single-record driver: fan out the card + its sub-resources, then provider-confirmed
/// pause/resume and the one-way destroy action.
///
/// Created per screen (not DI-injected) because the id is screen-bound; tests
/// supply their own instance via the widget constructor.
class CardDetailCubit extends Cubit<CardDetailState> {
  CardDetailCubit(this._repository, this._log)
    : super(const CardDetailInitial());

  final CardsRepository _repository;
  final LoggingService _log;
  bool Function()? isSessionActive;
  bool get _alive => !isClosed && (isSessionActive?.call() ?? true);
  int _request = 0;
  bool _acting = false;

  CardDetailLoaded? get _current {
    final state = this.state;
    return state is CardDetailLoaded ? state : null;
  }

  Future<void> load(String id) async {
    if (!_alive) return;
    final request = ++_request;
    if (state is! CardDetailLoaded) emit(const CardDetailLoading());

    // The card itself is the fatal dependency — fetch it alone so a real
    // failure message is surfaced instead of a generic one.
    final (card, cardFailure) = await _loadCard(id);
    if (!_alive || request != _request) return;
    if (card == null) {
      emit(
        CardDetailFailure(
          cardFailure ??
              const ApiFailure(
                kind: FailureKind.server,
                message: 'Could not load this card.',
              ),
        ),
      );
      return;
    }

    // Every sub-resource read is isolated: one failing endpoint leaves its
    // section empty instead of failing the whole screen.
    final results = await Future.wait<Object?>(<Future<Object?>>[
      _guard('locks', () => _repository.locks(id)),
      _guard('merchants', () => _repository.merchants(id)),
      _guard('categories', () => _repository.categories(id)),
      _guard('history', () => _repository.history(id)),
      _guard('transactions', () => _repository.transactions(id)),
      _guard('availability', () => _repository.availability(id)),
    ]);

    if (!_alive || request != _request) return;

    // Order must match the Future.wait above: locks, merchants, categories,
    // history, transactions.
    final locks = results[0] as List<CardLockDto>? ?? const <CardLockDto>[];
    final transactions = results[4];
    emit(
      CardDetailLoaded(
        card: card,
        availability: results[5] as CardAvailability?,
        variant: card.variantFor(locks),
        locks: locks,
        merchants:
            results[1] as List<CardMerchantDto>? ?? const <CardMerchantDto>[],
        categories:
            results[2] as List<CardCategoryDto>? ?? const <CardCategoryDto>[],
        history:
            results[3] as List<CardHistoryDto>? ?? const <CardHistoryDto>[],
        transactions: transactions is PaginatedResponse<CardTransaction>
            ? transactions.items
            : const <CardTransaction>[],
      ),
    );
  }

  /// Fetches the card, returning `(card, failure)`. A null card with a null
  /// failure means it failed unexpectedly (never a success-with-null).
  Future<(CardDto?, ApiFailure?)> _loadCard(String id) async {
    try {
      return (await _repository.get(id), null);
    } on ApiFailure catch (failure, stackTrace) {
      _log.error('[cards] card failed', failure, stackTrace);
      return (null, failure);
    } catch (error, stackTrace) {
      _log.error('[cards] card failed unexpectedly', error, stackTrace);
      return (null, null);
    }
  }

  /// Pull-to-refresh: keeps current data, ignores any stale error.
  Future<void> refresh(String id) async {
    if (!_alive) return;
    final current = _current;
    if (current == null) return load(id);
    emit(current.copyWith(clearError: true));
    await load(id);
  }

  /// Publishes only the provider-returned pause/resume state.
  Future<bool> setPaused({
    required bool paused,
    required String passcode,
  }) async {
    final current = _current;
    if (!_alive || current == null || _acting) return false;
    _acting = true;

    try {
      final updated = paused
          ? await _repository.pause(current.card.id, passcode: passcode)
          : await _repository.resume(current.card.id, passcode: passcode);
      final latest = _current;
      if (_alive && latest != null) emit(latest.copyWith(card: updated));
      return _alive;
    } on ApiFailure catch (failure, stackTrace) {
      _log.error(
        '[cards] ${paused ? 'pause' : 'resume'} failed',
        failure,
        stackTrace,
      );
      final latest = _current;
      if (_alive && latest != null) {
        emit(latest.copyWith(card: current.card, error: failure.message));
      }
      return false;
    } catch (error, stack) {
      _log.error('[cards] action failed unexpectedly', error, stack);
      final latest = _current;
      if (_alive && latest != null) {
        emit(
          latest.copyWith(
            error:
                'Could not confirm the card action. Refresh its status before retrying.',
          ),
        );
      }
      return false;
    } finally {
      _acting = false;
    }
  }

  /// Permanently destroys a card. Returns whether the server
  /// accepted it; on success the stored card is replaced with the returned
  /// CANCELLED record.
  Future<bool> destroy({
    required String passcode,
    String? cancellationReason,
  }) async {
    final current = _current;
    if (!_alive || current == null || _acting) return false;
    _acting = true;

    try {
      final updated = await _repository.retire(
        current.card.id,
        passcode: passcode,
      );
      final latest = _current;
      if (_alive && latest != null) emit(latest.copyWith(card: updated));
      return _alive;
    } on ApiFailure catch (failure, stackTrace) {
      _log.error('[cards] destroy failed', failure, stackTrace);
      final latest = _current;
      if (_alive && latest != null) {
        emit(latest.copyWith(error: failure.message));
      }
      return false;
    } catch (error, stack) {
      _log.error('[cards] action failed unexpectedly', error, stack);
      final latest = _current;
      if (_alive && latest != null) {
        emit(
          latest.copyWith(
            error:
                'Could not confirm the card action. Refresh its status before retrying.',
          ),
        );
      }
      return false;
    } finally {
      _acting = false;
    }
  }

  /// Runs [call], swallowing any error so one dead endpoint cannot take the
  /// screen down with it — the section just stays empty and its logs are kept.
  Future<Object?> _guard<T>(String label, Future<T> Function() call) async {
    try {
      return await call();
    } on ApiFailure catch (failure, stackTrace) {
      _log.error('[cards] $label failed', failure, stackTrace);
      return null;
    } catch (error, stackTrace) {
      // An unexpected error here would fail the whole Future.wait and strand
      // the screen on its skeleton, so it is isolated like an ApiFailure.
      _log.error('[cards] $label failed unexpectedly', error, stackTrace);
      return null;
    }
  }
}
