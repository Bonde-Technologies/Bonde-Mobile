import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/services/logging_service.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'data/card_models.dart';
import 'data/cards_repository.dart';
import 'data/create_card_models.dart';

/// The wizard's position in its three-step flow.
enum CreateCardStep { details, rules, review }

/// Full create-card form state. Per-screen (like the detail cubit) because the
/// step + form fields are screen-bound; tests inject their own instance.
///
/// Money stays text through the whole feature: the fields hold what the user
/// typed ([maxSpendLimit], [monthlyLimit]) and only normalize to strict
/// two-decimal strings when a request is built (`submit`).
class CreateCardState {
  const CreateCardState({
    this.step = CreateCardStep.details,
    this.variant = CardVariant.selfDestruct,
    this.nickname = '',
    this.maxSpendLimit = '',
    this.monthlyLimit = '',
    this.usageLimit = 1,
    this.start,
    this.end,
    this.merchants = const <String>[],
    this.categories = const <CardRestrictedCategory>{},
    this.isSubmitting = false,
    this.error,
  });

  final CreateCardStep step;

  /// Selected card type (the create-flow reuses the presentation [CardVariant]
  /// enum as the type selector — labels and icons already exist).
  final CardVariant variant;

  final String nickname;

  /// Optional per-transaction cap, raw text (`10000`, `1250.50`). Sent on the
  /// card for every variant except budget-locked.
  final String maxSpendLimit;

  /// Monthly cap for the budget variant, raw text. Sent both on the card
  /// (`monthlyLimit`) and in the BUDGET lock config.
  final String monthlyLimit;

  /// SELF_DESTRUCT: successful transactions before the card destroys itself.
  final int usageLimit;

  /// TIME: window the card is active within.
  final DateTime? start;
  final DateTime? end;

  /// MERCHANT: free-text allowlist entries.
  final List<String> merchants;

  /// CATEGORY: allowed restricted categories.
  final Set<CardRestrictedCategory> categories;

  final bool isSubmitting;

  /// Step-local validation or submit error shown as an inline banner.
  final String? error;

  CreateCardState copyWith({
    CreateCardStep? step,
    CardVariant? variant,
    String? nickname,
    String? maxSpendLimit,
    String? monthlyLimit,
    int? usageLimit,
    DateTime? start,
    DateTime? end,
    List<String>? merchants,
    Set<CardRestrictedCategory>? categories,
    bool? isSubmitting,
    String? error,
    bool clearError = false,
  }) => CreateCardState(
    step: step ?? this.step,
    variant: variant ?? this.variant,
    nickname: nickname ?? this.nickname,
    maxSpendLimit: maxSpendLimit ?? this.maxSpendLimit,
    monthlyLimit: monthlyLimit ?? this.monthlyLimit,
    usageLimit: usageLimit ?? this.usageLimit,
    start: start ?? this.start,
    end: end ?? this.end,
    merchants: merchants ?? this.merchants,
    categories: categories ?? this.categories,
    isSubmitting: isSubmitting ?? this.isSubmitting,
    error: clearError ? null : error ?? this.error,
  );
}

/// Drives the create-card wizard's three steps and orchestrates the create →
/// lock → allowlists calls on submit.
///
/// Validation lives here, not in the widgets: every step is validated before
/// advancing, and `submit` re-validates defensively before touching the API.
class CreateCardCubit extends Cubit<CreateCardState> {
  CreateCardCubit(this._repository, this._log)
    : super(const CreateCardState());

  final CardsRepository _repository;
  final LoggingService _log;

  CreateCardState get _state => state;

  // --- Form field mutations -----------------------------------------------

  void setNickname(String value) =>
      emit(_state.copyWith(nickname: value, clearError: true));

  void setMaxSpendLimit(String value) =>
      emit(_state.copyWith(maxSpendLimit: value, clearError: true));

  void setMonthlyLimit(String value) =>
      emit(_state.copyWith(monthlyLimit: value, clearError: true));

  void setUsageLimit(int value) =>
      emit(_state.copyWith(usageLimit: value, clearError: true));

  void setStart(DateTime? value) =>
      emit(_state.copyWith(start: value, clearError: true));

  void setEnd(DateTime? value) =>
      emit(_state.copyWith(end: value, clearError: true));

  /// Switching type resets the previous type's rule fields so stale values can
  /// never leak into the next variant's requests or review summary.
  void selectVariant(CardVariant variant) {
    if (variant == _state.variant) return;
    emit(
      _state.copyWith(
        variant: variant,
        usageLimit: 1,
        start: null,
        end: null,
        monthlyLimit: '',
        merchants: const <String>[],
        categories: const <CardRestrictedCategory>{},
        clearError: true,
      ),
    );
  }

  void addMerchant(String name) {
    final String trimmed = name.trim();
    if (trimmed.isEmpty || _state.merchants.contains(trimmed)) return;
    emit(
      _state.copyWith(
        merchants: <String>[..._state.merchants, trimmed],
        clearError: true,
      ),
    );
  }

  void removeMerchant(String name) => emit(
    _state.copyWith(
      merchants: _state.merchants.where((String m) => m != name).toList(),
    ),
  );

  void toggleCategory(CardRestrictedCategory category) {
    final Set<CardRestrictedCategory> next = Set<CardRestrictedCategory>.of(
      _state.categories,
    );
    if (!next.add(category)) next.remove(category);
    emit(_state.copyWith(categories: next, clearError: true));
  }

  // --- Step navigation ------------------------------------------------------

  /// Validates the current step and advances. Returns whether it moved on; on
  /// failure the error is surfaced inline for the step to display.
  bool next() {
    final String? stepError = _validateStep(_state.step);
    if (stepError != null) {
      emit(_state.copyWith(error: stepError));
      return false;
    }
    emit(
      _state.copyWith(
        step: switch (_state.step) {
          CreateCardStep.details => CreateCardStep.rules,
          CreateCardStep.rules => CreateCardStep.review,
          CreateCardStep.review => CreateCardStep.review,
        },
        clearError: true,
      ),
    );
    return true;
  }

  void previous() {
    if (_state.step == CreateCardStep.details) return;
    emit(
      _state.copyWith(
        step: switch (_state.step) {
          CreateCardStep.review => CreateCardStep.rules,
          CreateCardStep.rules => CreateCardStep.details,
          CreateCardStep.details => CreateCardStep.details,
        },
        clearError: true,
      ),
    );
  }

  // --- Submission -----------------------------------------------------------

  /// Orchestrates `create card → lock (per type) → merchants → categories`.
  /// Returns whether the card was created. The screen turns a `true` result
  /// into the success snackbar + pop; the cards list refreshes on its return.
  Future<bool> submit() async {
    if (_state.isSubmitting) return false;

    final String? validation = _validateStep(_state.step);
    final String? fullError =
        validation ?? _validateDetails() ?? _validateRules();
    if (fullError != null) {
      emit(_state.copyWith(error: fullError));
      return false;
    }

    emit(_state.copyWith(isSubmitting: true, clearError: true));
    try {
      final CardDto card = await _repository.createCard(_buildCreateRequest());
      if (_state.variant != CardVariant.standard) {
        await _repository.addLock(card.id, _buildLockRequest());
      }
      for (final String name in _state.merchants) {
        await _repository.addMerchant(
          card.id,
          AddMerchantRequest(merchantName: name),
        );
      }
      for (final CardRestrictedCategory category in _state.categories) {
        await _repository.addCategory(
          card.id,
          AddCategoryRequest(category: category),
        );
      }
      if (isClosed) return false;
      emit(_state.copyWith(isSubmitting: false));
      return true;
    } on ApiFailure catch (failure, stackTrace) {
      _log.error('[cards] create failed', failure, stackTrace);
      if (!isClosed) {
        emit(_state.copyWith(isSubmitting: false, error: failure.message));
      }
      return false;
    } catch (error, stackTrace) {
      _log.error('[cards] create failed unexpectedly', error, stackTrace);
      if (!isClosed) {
        emit(
          _state.copyWith(
            isSubmitting: false,
            error: 'Something went wrong. Please try again.',
          ),
        );
      }
      return false;
    }
  }

  // --- Request building ------------------------------------------------------

  CreateCardRequest _buildCreateRequest() {
    final String? money =
        _state.variant == CardVariant.budgetLocked
            ? normalizeAmount(_state.monthlyLimit)
            : normalizeAmount(_state.maxSpendLimit);
    return CreateCardRequest(
      nickname: _state.nickname.trim(),
      maxSpendLimit: _state.variant == CardVariant.budgetLocked ? null : money,
      monthlyLimit: _state.variant == CardVariant.budgetLocked ? money : null,
    );
  }

  AddLockRequest _buildLockRequest() => switch (_state.variant) {
    CardVariant.selfDestruct => AddLockRequest.selfDestruct(_state.usageLimit),
    CardVariant.timeLocked => AddLockRequest.time(
      start: _state.start!,
      end: _state.end!,
    ),
    CardVariant.budgetLocked => AddLockRequest.budget(
      normalizeAmount(_state.monthlyLimit)!,
    ),
    CardVariant.merchantLocked => AddLockRequest.merchant(),
    CardVariant.categoryLocked => AddLockRequest.category(),
    CardVariant.standard => throw StateError(
      'standard cards carry no lock request',
    ),
  };

  // --- Validation --------------------------------------------------------------

  String? _validateStep(CreateCardStep step) => switch (step) {
    CreateCardStep.details => _validateDetails(),
    CreateCardStep.rules => _validateRules(),
    CreateCardStep.review => null,
  };

  String? _validateDetails() {
    if (_state.nickname.trim().isEmpty) return 'Give your card a nickname.';
    if (_state.variant != CardVariant.budgetLocked) {
      final String raw = _state.maxSpendLimit.trim();
      if (raw.isNotEmpty && normalizeAmount(raw) == null) {
        return 'Enter a valid maximum spend limit.';
      }
    }
    return null;
  }

  String? _validateRules() => switch (_state.variant) {
    CardVariant.selfDestruct => _state.usageLimit < 1
        ? 'Set how many uses before the card self-destructs.'
        : null,
    CardVariant.timeLocked => _validateTimeWindow(),
    CardVariant.budgetLocked =>
      normalizeAmount(_state.monthlyLimit) == null
          ? 'Enter a monthly budget for the card.'
          : null,
    CardVariant.merchantLocked => _state.merchants.isEmpty
        ? 'Add at least one allowed merchant.'
        : null,
    CardVariant.categoryLocked => _state.categories.isEmpty
        ? 'Select at least one allowed category.'
        : null,
    CardVariant.standard => null,
  };

  String? _validateTimeWindow() {
    if (_state.start == null) return 'Pick when the card becomes active.';
    if (_state.end == null) return 'Pick when the card expires.';
    if (!_state.end!.isAfter(_state.start!)) {
      return 'Expiry must be after the start.';
    }
    return null;
  }

  /// Normalizes typed money to the backend's strict `nnnn.nn` decimal form, or
  /// returns `null` when the text is blank/unparseable/non-positive.
  static String? normalizeAmount(String raw) {
    final String trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    final double? parsed = double.tryParse(trimmed);
    if (parsed == null || parsed <= 0) return null;
    return parsed.toStringAsFixed(2);
  }
}