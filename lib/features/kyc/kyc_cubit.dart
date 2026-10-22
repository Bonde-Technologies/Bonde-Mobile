import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/services/logging_service.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'data/kyc_repository.dart';
import 'data/kyc_status.dart';

/// KYC verification screen state.
sealed class KycState {
  const KycState();
}

class KycInitial extends KycState {
  const KycInitial();
}

class KycLoading extends KycState {
  const KycLoading();
}

class KycLoaded extends KycState {
  const KycLoaded({required this.status, this.submitting = false, this.error});

  final KycStatus status;

  /// True while a verify request is in flight — blocks the submit button.
  final bool submitting;

  /// Inline message from a rejected verify attempt (kept separate from a
  /// load failure so the form survives a bad attempt).
  final String? error;
}

class KycFailure extends KycState {
  const KycFailure(this.failure);

  final ApiFailure failure;
}

/// Drives the identity-verification screen: load current status, then submit
/// a BVN + NIN. Created per screen (tests supply their own), like
/// `ApprovalDetailCubit`.
class KycCubit extends Cubit<KycState> {
  KycCubit(this._repository, this._log) : super(const KycInitial());

  final KycRepository _repository;
  final LoggingService _log;

  Future<void> load() async {
    if (state is! KycLoaded) emit(const KycLoading());
    try {
      final status = await _repository.status();
      emit(KycLoaded(status: status));
    } on ApiFailure catch (failure, stackTrace) {
      _log.error('[kyc] status load failed', failure, stackTrace);
      emit(KycFailure(failure));
    }
  }

  /// Verifies the BVN and stores the NIN. A rejected attempt keeps the form on
  /// screen with an inline [KycLoaded.error]; an infrastructure failure from
  /// `load` is not reachable here.
  Future<void> submit({required String bvn, required String nin}) async {
    final current = state;
    if (current is! KycLoaded || current.submitting) return;

    emit(KycLoaded(status: current.status, submitting: true));
    try {
      final status = await _repository.verify(bvn: bvn, nin: nin);
      if (isClosed) return;
      emit(
        KycLoaded(
          status: status,
          error: status.status == 'FAILED'
              ? 'We could not verify your BVN. Check your details and try again.'
              : null,
        ),
      );
    } on ApiFailure catch (failure, stackTrace) {
      _log.error('[kyc] verify failed', failure, stackTrace);
      emit(KycLoaded(status: current.status, error: failure.message));
    }
  }
}
