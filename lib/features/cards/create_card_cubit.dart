import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/services/logging_service.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'data/card_access.dart';
import 'data/card_models.dart';
import 'data/cards_repository.dart';
import 'data/create_card_models.dart';

/// The wizard's position in its three-step flow.
enum CreateCardStep { details, rules, review }

/// Self-destruct usage choice: a single successful transaction, or a countable
/// number of them before the card deactivates.
enum UsageLimitType { singleUse, multiUse }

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
    this.brand,
    this.maxSpendLimit = '',
    this.monthlyLimit = '',
    this.usageLimitType = UsageLimitType.singleUse,
    this.usageLimit = 1,
    this.start,
    this.end,
    this.merchants = const <String>[],
    this.merchantLabels = const {},
    this.pendingMerchantLabel = '',
    this.categories = const <CardRestrictedCategory>{},
    this.allowTopUp = true,
    this.notifyHalfSpent = true,
    this.notifyLowBalance = true,
    this.notifyBudgetReached = true,
    this.isSubmitting = false,
    this.error,
    this.access,
    this.checkingAccess = false,
  });

  final CreateCardStep step;
  final CardCreationAccess? access;
  final bool checkingAccess;
  bool get creationBlocked => access?.blocks(variant) ?? false;

  /// Selected card type (the create-flow reuses the presentation [CardVariant]
  /// enum as the type selector — labels and icons already exist).
  final CardVariant variant;

  final String nickname;
  final String? brand;
  String get issueFee {
    for (final programme in access?.programmes ?? <CardProgramme>[]) {
      if (programme.brand == brand) return programme.issueFee;
    }
    return access?.issueFee ?? '0.00';
  }

  /// Name shared by the review and create request when the input is blank.
  String get resolvedNickname =>
      nickname.trim().isEmpty ? '${variant.label} Card' : nickname.trim();

  bool get requiresMaxSpendLimit =>
      variant != CardVariant.standard && variant != CardVariant.budgetLocked;

  /// Per-transaction cap, raw text (`10000`, `1250.50`). Required wherever
  /// the field is shown (all variants except Standard and Budget-Locked).
  final String maxSpendLimit;

  /// Monthly cap for the budget variant, raw text. Sent both on the card
  /// (`monthlyLimit`) and in the BUDGET lock config.
  final String monthlyLimit;

  /// SELF_DESTRUCT: single-use vs a countable multi-use limit.
  final UsageLimitType usageLimitType;

  /// SELF_DESTRUCT: successful transactions before the card destroys itself.
  final int usageLimit;

  /// TIME: window the card is active within.
  final DateTime? start;
  final DateTime? end;

  /// MERCHANT: free-text allowlist entries.
  final List<String> merchants;
  final Map<String, String> merchantLabels;
  final String pendingMerchantLabel;

  /// CATEGORY: allowed restricted categories.
  final Set<CardRestrictedCategory> categories;

  /// BUDGET: whether top-ups are allowed and which notifications fire.
  final bool allowTopUp;
  final bool notifyHalfSpent;
  final bool notifyLowBalance;
  final bool notifyBudgetReached;

  final bool isSubmitting;

  /// Validation or submit error shown as a toast by the screen.
  final String? error;

  CreateCardState copyWith({
    CreateCardStep? step,
    CardVariant? variant,
    String? nickname,
    String? brand,
    String? maxSpendLimit,
    String? monthlyLimit,
    UsageLimitType? usageLimitType,
    int? usageLimit,
    DateTime? start,
    DateTime? end,
    List<String>? merchants,
    Map<String, String>? merchantLabels,
    String? pendingMerchantLabel,
    Set<CardRestrictedCategory>? categories,
    bool? allowTopUp,
    bool? notifyHalfSpent,
    bool? notifyLowBalance,
    bool? notifyBudgetReached,
    bool? isSubmitting,
    String? error,
    bool clearError = false,
    CardCreationAccess? access,
    bool? checkingAccess,
  }) => CreateCardState(
    step: step ?? this.step,
    variant: variant ?? this.variant,
    nickname: nickname ?? this.nickname,
    brand: brand ?? this.brand,
    maxSpendLimit: maxSpendLimit ?? this.maxSpendLimit,
    monthlyLimit: monthlyLimit ?? this.monthlyLimit,
    usageLimitType: usageLimitType ?? this.usageLimitType,
    usageLimit: usageLimit ?? this.usageLimit,
    start: start ?? this.start,
    end: end ?? this.end,
    merchants: merchants ?? this.merchants,
    merchantLabels: merchantLabels ?? this.merchantLabels,
    pendingMerchantLabel: pendingMerchantLabel ?? this.pendingMerchantLabel,
    categories: categories ?? this.categories,
    allowTopUp: allowTopUp ?? this.allowTopUp,
    notifyHalfSpent: notifyHalfSpent ?? this.notifyHalfSpent,
    notifyLowBalance: notifyLowBalance ?? this.notifyLowBalance,
    notifyBudgetReached: notifyBudgetReached ?? this.notifyBudgetReached,
    isSubmitting: isSubmitting ?? this.isSubmitting,
    error: clearError ? null : error ?? this.error,
    access: access ?? this.access,
    checkingAccess: checkingAccess ?? this.checkingAccess,
  );
}

/// Drives the create-card wizard's three steps and orchestrates the create →
/// lock → allowlists calls on submit.
///
/// Validation lives here, not in the widgets: every step is validated before
/// advancing, and `submit` re-validates defensively before touching the API.
class CreateCardCubit extends Cubit<CreateCardState> {
  CreateCardCubit(this._repository, this._log, {CreateCardState? initialState})
    : super(initialState ?? const CreateCardState());

  final CardsRepository _repository;
  final LoggingService _log;

  CreateCardState get _state => state;

  Future<bool> checkAccess() async {
    final handoff = _handoffActive;
    bool owned() => !isClosed && (handoff?.call() ?? true);
    if (!owned()) return false;
    emit(state.copyWith(checkingAccess: true, clearError: true));
    try {
      final access = await _repository.creationAccess();
      if (!owned()) return false;
      final available = access.programmes;
      final defaultBrand = available.any((p) => p.brand == access.defaultBrand)
          ? access.defaultBrand
          : (available.isEmpty ? null : available.first.brand);
      emit(
        state.copyWith(
          access: access,
          checkingAccess: false,
          brand: state.brand ?? defaultBrand,
        ),
      );
      return !state.creationBlocked;
    } catch (error, stack) {
      _log.error('[cards] creation access failed', error, stack);
      if (owned()) {
        emit(
          state.copyWith(
            checkingAccess: false,
            error: error is ApiFailure
                ? error.message
                : 'Could not check card availability. Please try again.',
          ),
        );
      }
      return false;
    }
  }

  /// Shared by creation and editing so both forms validate and encode alike.
  String? get formError => _validateBasics() ?? _validateRules();
  CreateCardRequest get cardRequest => _buildCreateRequest();
  AddLockRequest get lockRequest => _buildLockRequest();

  // --- Form field mutations -----------------------------------------------

  void selectBrand(String brand) {
    if (state.access?.programmes.any((p) => p.brand == brand) != true) return;
    emit(state.copyWith(brand: brand, clearError: true));
  }

  void setNickname(String value) =>
      emit(_state.copyWith(nickname: value, clearError: true));

  void setMaxSpendLimit(String value) =>
      emit(_state.copyWith(maxSpendLimit: value, clearError: true));

  void setMonthlyLimit(String value) =>
      emit(_state.copyWith(monthlyLimit: value, clearError: true));

  void setUsageLimit(int value) =>
      emit(_state.copyWith(usageLimit: value, clearError: true));

  /// Picking single-use collapses the limit to 1; picking multi-use seeds a
  /// countable value (at least 2) so the number field is never left at 1.
  void setUsageLimitType(UsageLimitType type) => emit(
    _state.copyWith(
      usageLimitType: type,
      usageLimit: type == UsageLimitType.singleUse
          ? 1
          : (_state.usageLimit < 2 ? 2 : _state.usageLimit),
      clearError: true,
    ),
  );

  void setAllowTopUp(bool value) =>
      emit(_state.copyWith(allowTopUp: value, clearError: true));

  void setNotifyHalfSpent(bool value) =>
      emit(_state.copyWith(notifyHalfSpent: value, clearError: true));

  void setNotifyLowBalance(bool value) =>
      emit(_state.copyWith(notifyLowBalance: value, clearError: true));

  void setNotifyBudgetReached(bool value) =>
      emit(_state.copyWith(notifyBudgetReached: value, clearError: true));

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
        usageLimitType: UsageLimitType.singleUse,
        usageLimit: 1,
        start: null,
        end: null,
        monthlyLimit: '',
        merchants: const <String>[],
        merchantLabels: const {},
        pendingMerchantLabel: '',
        categories: const <CardRestrictedCategory>{},
        clearError: true,
      ),
    );
  }

  void setPendingMerchant(String label) => emit(
    _state.copyWith(pendingMerchantLabel: label.trim(), clearError: true),
  );
  void labelMerchant(String id, String label) => emit(
    _state.copyWith(merchantLabels: {..._state.merchantLabels, id: label}),
  );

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

  void clearMerchants() => emit(_state.copyWith(merchants: const <String>[]));

  void toggleCategory(CardRestrictedCategory category) {
    final Set<CardRestrictedCategory> next = Set<CardRestrictedCategory>.of(
      _state.categories,
    );
    if (!next.add(category)) next.remove(category);
    emit(_state.copyWith(categories: next, clearError: true));
  }

  // --- Step navigation ------------------------------------------------------

  /// Validates the current step and advances. Returns whether it moved on; on
  /// failure the screen displays the error as a toast.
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

  /// Jumps straight to a step (the review screen's edit affordances), clearing
  /// any stale error.
  void goTo(CreateCardStep step) =>
      emit(_state.copyWith(step: step, clearError: true));

  // --- Submission -----------------------------------------------------------

  /// Creates the card and its complete rule configuration in one transaction.
  /// Returns whether the card was created. The screen turns a `true` result
  /// into the success snackbar + pop; the cards list refreshes on its return.
  bool Function()? _handoffActive;
  void bindHandoff(bool Function()? active) {
    _handoffActive = active;
  }

  Future<bool> submit({required String passcode, String? quotedFee}) async {
    final handoff = _handoffActive;
    bool owned() => !isClosed && (handoff?.call() ?? true);
    if (!owned()) return false;
    if (_state.isSubmitting || _state.checkingAccess) return false;

    final String? validation = _validateStep(_state.step);
    final String? fullError =
        validation ?? _validateBasics() ?? _validateRules();
    if (fullError != null) {
      emit(_state.copyWith(error: fullError));
      return false;
    }

    if (!await checkAccess() || !owned()) return false;
    final refreshedError = _validateBasics();
    if (refreshedError != null ||
        (quotedFee != null && quotedFee != state.issueFee)) {
      emit(
        state.copyWith(
          error:
              refreshedError ??
              'The issuance fee has changed. Review the new fee before creating your card.',
        ),
      );
      return false;
    }

    emit(_state.copyWith(isSubmitting: true, clearError: true));
    try {
      var request = _buildCreateRequest();
      if (_state.variant != CardVariant.standard) {
        request = request.copyWith(
          configuration: {
            'config': _buildLockRequest().config,
            'merchants': _state.merchants,
            if (_state.pendingMerchantLabel.isNotEmpty)
              'pendingMerchantLabel': _state.pendingMerchantLabel,
            'categories': [
              for (final category in _state.categories)
                AddCategoryRequest(category: category).toJson()['category'],
            ],
          },
        );
      }
      await _repository.createCard(
        request,
        passcode: passcode,
        quotedFee: quotedFee ?? _state.issueFee,
      );
      if (!owned()) return false;
      emit(_state.copyWith(isSubmitting: false));
      return true;
    } on ApiFailure catch (failure, stackTrace) {
      _log.error('[cards] create failed', failure, stackTrace);
      if (failure.statusCode == 403 && owned()) {
        await checkAccess();
        if (owned() && state.creationBlocked) {
          emit(state.copyWith(isSubmitting: false, clearError: true));
          return false;
        }
      }
      if (owned()) {
        emit(_state.copyWith(isSubmitting: false, error: failure.message));
      }
      return false;
    } catch (error, stackTrace) {
      _log.error('[cards] create failed unexpectedly', error, stackTrace);
      if (owned()) {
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
    final String? money = _state.variant == CardVariant.budgetLocked
        ? normalizeAmount(_state.monthlyLimit)
        : normalizeAmount(_state.maxSpendLimit);
    final bool isBudget = _state.variant == CardVariant.budgetLocked;
    return CreateCardRequest(
      ruleType: switch (_state.variant) {
        CardVariant.standard => null,
        CardVariant.selfDestruct => CardLockType.selfDestruct,
        CardVariant.timeLocked => CardLockType.time,
        CardVariant.budgetLocked => CardLockType.budget,
        CardVariant.merchantLocked => CardLockType.merchant,
        CardVariant.categoryLocked => CardLockType.category,
      },
      nickname: _state.resolvedNickname,
      brand: _state.brand,
      maxSpendLimit: _state.requiresMaxSpendLimit ? money : null,
      monthlyLimit: isBudget ? money : null,
      allowTopUp: isBudget ? _state.allowTopUp : null,
      notifyHalfSpent: isBudget ? _state.notifyHalfSpent : null,
      notifyLowBalance: isBudget ? _state.notifyLowBalance : null,
      notifyBudgetReached: isBudget ? _state.notifyBudgetReached : null,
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
    CreateCardStep.details => null,
    CreateCardStep.rules => _validateBasics() ?? _validateRules(),
    CreateCardStep.review => null,
  };

  /// Optional nickname and the required per-transaction cap where applicable.
  String? _validateBasics() {
    if (_state.brand != null &&
        !(_state.access?.programmes.any((p) => p.brand == _state.brand) ??
            false)) {
      return 'Choose an available card network.';
    }
    final String nickname = _state.nickname.trim();
    if (nickname.length > 25) return 'Nickname must be 25 characters or fewer.';
    if (_state.requiresMaxSpendLimit) {
      final String raw = _state.maxSpendLimit.trim();
      if (raw.isEmpty) {
        return 'Enter a maximum spending limit for the card.';
      }
      if (normalizeAmount(raw) == null) {
        return 'Enter a valid maximum spend limit.';
      }
    }
    return null;
  }

  String? _validateRules() => switch (_state.variant) {
    CardVariant.selfDestruct =>
      _state.usageLimitType == UsageLimitType.multiUse && _state.usageLimit < 2
          ? 'Set at least 2 uses for a multi-use card.'
          : null,
    CardVariant.timeLocked => _validateTimeWindow(),
    CardVariant.budgetLocked =>
      normalizeAmount(_state.monthlyLimit) == null
          ? 'Enter a monthly budget for the card.'
          : null,
    CardVariant.merchantLocked =>
      _state.merchants.isEmpty && _state.pendingMerchantLabel.isEmpty
          ? 'Choose a merchant or enter one to set up after creation.'
          : null,
    CardVariant.categoryLocked =>
      _state.categories.isEmpty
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
    if (!RegExp(r'^\d{1,12}(\.\d{1,2})?$').hasMatch(trimmed)) return null;
    final parts = trimmed.split('.');
    if (BigInt.parse(parts.join().padRight(parts[0].length + 2, '0')) ==
        BigInt.zero) {
      return null;
    }
    return '${parts[0]}.${(parts.length > 1 ? parts[1] : '').padRight(2, '0')}';
  }
}
