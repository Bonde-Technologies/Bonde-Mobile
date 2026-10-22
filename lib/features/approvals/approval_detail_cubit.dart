import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/services/logging_service.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../wallet/data/wallet_repository.dart';
import 'data/approval_item.dart';
import 'data/approvals_repository.dart';

/// Approval Detail screen state.
sealed class ApprovalDetailState {
  const ApprovalDetailState();
}

class ApprovalDetailInitial extends ApprovalDetailState {
  const ApprovalDetailInitial();
}

class ApprovalDetailLoading extends ApprovalDetailState {
  const ApprovalDetailLoading();
}

class ApprovalDetailLoaded extends ApprovalDetailState {
  const ApprovalDetailLoaded({required this.item, this.error});

  final ApprovalItem item;

  /// Transient action error preserved for inline retry messaging.
  final String? error;
}

class ApprovalDetailFailure extends ApprovalDetailState {
  const ApprovalDetailFailure(this.failure);

  final ApiFailure failure;
}

/// Single-record driver: fetch, optimistic decide, and requester-note edits.
///
/// Created per screen (not DI-injected) because the id is screen-bound; tests
/// supply their own instance via the widget constructor.
class ApprovalDetailCubit extends Cubit<ApprovalDetailState> {
  ApprovalDetailCubit(this._repository, this._log)
    : super(const ApprovalDetailInitial());

  final ApprovalsRepository _repository;
  final LoggingService _log;

  Future<void> load(String id) async {
    if (state is! ApprovalDetailLoaded) {
      emit(const ApprovalDetailLoading());
    }

    try {
      final item = await _repository.get(id);
      emit(ApprovalDetailLoaded(item: item));
    } on ApiFailure catch (failure, stackTrace) {
      _log.error('[approvals] detail load failed', failure, stackTrace);
      emit(ApprovalDetailFailure(failure));
    }
  }

  /// Optimistically updates the record, then records the decision. Returns
  /// whether the server accepted it (false ⇒ revert + state.error).
  Future<bool> decide({required bool approve}) async {
    final current = _current;
    if (current == null) return false;

    final optimised = current.item.copyWith(
      status: approve ? ApprovalStatus.approved : ApprovalStatus.declined,
    );
    emit(ApprovalDetailLoaded(item: optimised));

    try {
      final updated = await _repository.decide(
        id: current.item.id,
        approve: approve,
      );
      walletRevision.value++;
      emit(ApprovalDetailLoaded(item: updated));
      return true;
    } on ApiFailure catch (failure, stackTrace) {
      _log.error('[approvals] detail decide failed', failure, stackTrace);
      emit(ApprovalDetailLoaded(item: current.item, error: failure.message));
      return false;
    }
  }

  /// Saves/updates the requester note. Returns whether it succeeded.
  Future<bool> saveNotes(String notes) async {
    final current = _current;
    if (current == null) return false;

    try {
      final updated = await _repository.updateNotes(
        id: current.item.id,
        notes: notes.trim(),
      );
      emit(ApprovalDetailLoaded(item: updated));
      return true;
    } on ApiFailure catch (failure, stackTrace) {
      _log.error('[approvals] updateNotes failed', failure, stackTrace);
      emit(ApprovalDetailLoaded(item: current.item, error: failure.message));
      return false;
    }
  }

  ApprovalDetailLoaded? get _current {
    final state = this.state;
    return state is ApprovalDetailLoaded ? state : null;
  }
}
