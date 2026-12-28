import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/services/logging_service.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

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

/// Server-confirmed approval details; late reads and duplicate decisions are fenced.
class ApprovalDetailCubit extends Cubit<ApprovalDetailState> {
  ApprovalDetailCubit(this._repository, this._log)
    : super(const ApprovalDetailInitial());
  final ApprovalsRepository _repository;
  final LoggingService _log;
  bool Function()? isSessionActive;
  bool get _alive => !isClosed && (isSessionActive?.call() ?? true);
  int _request = 0;
  bool _deciding = false;
  ApprovalDetailLoaded? get _current =>
      state is ApprovalDetailLoaded ? state as ApprovalDetailLoaded : null;
  Future<void> load(String id) async {
    if (!_alive || _deciding) return;
    final request = ++_request;
    if (_current == null) emit(const ApprovalDetailLoading());
    try {
      final item = await _repository.get(id);
      if (_alive && request == _request) emit(ApprovalDetailLoaded(item: item));
    } catch (error, stack) {
      if (!_alive || request != _request) return;
      _log.error('[approvals] detail failed', error, stack);
      final failure = error is ApiFailure
          ? error
          : const ApiFailure(
              kind: FailureKind.server,
              message: 'Could not load this request.',
            );
      final current = _current;
      if (current == null) {
        emit(ApprovalDetailFailure(failure));
      } else {
        emit(ApprovalDetailLoaded(item: current.item, error: failure.message));
      }
    }
  }

  Future<bool> decide({required bool approve, required String passcode}) async {
    final current = _current;
    if (!_alive ||
        current == null ||
        current.item.status != ApprovalStatus.pending ||
        _deciding) {
      return false;
    }
    _deciding = true;
    final request = ++_request;
    try {
      final item = await _repository.decide(
        id: current.item.id,
        approve: approve,
        passcode: passcode,
      );
      if (!_alive || request != _request) return false;
      emit(
        ApprovalDetailLoaded(
          item: item,
          error: item.status == ApprovalStatus.pending
              ? 'The decision is not confirmed. Refresh its status before retrying.'
              : null,
        ),
      );
      return item.status ==
          (approve ? ApprovalStatus.approved : ApprovalStatus.declined);
    } catch (error, stack) {
      _log.error('[approvals] detail decision failed', error, stack);
      if (_alive && request == _request) {
        emit(
          ApprovalDetailLoaded(
            item: error is ApprovalAlreadyDecided ? error.item : current.item,
            error: error is ApprovalAlreadyDecided
                ? 'This request was already decided. The recorded status is shown below.'
                : error is ApiFailure
                ? error.message
                : 'Could not confirm the decision. Refresh its status before retrying.',
          ),
        );
      }
      return false;
    } finally {
      _deciding = false;
    }
  }
}
