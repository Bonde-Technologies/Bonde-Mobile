import 'package:dio/dio.dart';

import 'finance_handoff_owner.dart';
import 'finance_repository.dart';
import 'kyc_entry_repository.dart';

/// Reuses the banking journey while retaining the original caller's intent.
/// Each invocation captures the child's cancellation token; parent coverage by
/// this known child is allowed, but retirement can never acquire a new owner.
class BankingEntryRepository extends KycEntryRepository {
  BankingEntryRepository(this.repository, this.owner) : super(repository.api);
  final FinanceRepository repository;
  final FinanceHandoffOwner owner;
  void _bind(CancelToken cancel) {
    repository.bindHandoff(
      FinanceRequestScope(
        cancel: cancel,
        isActive: () => owner.owned,
        owner: owner.account!,
      ),
    );
  }

  @override
  Future<Map<String, dynamic>> overview(CancelToken cancel) {
    _bind(cancel);
    return repository.overview();
  }

  @override
  Future<Map<String, dynamic>> profile(CancelToken cancel) {
    _bind(cancel);
    return repository.profile();
  }

  @override
  Future<Map<String, dynamic>> consent(CancelToken cancel) {
    _bind(cancel);
    return repository.bankConsent();
  }

  @override
  Future<void> updatePhone(String phone, CancelToken cancel) {
    _bind(cancel);
    return repository.updatePhone(phone);
  }

  @override
  Future<Map<String, dynamic>> start(
    Map<String, dynamic> body,
    CancelToken cancel,
  ) {
    _bind(cancel);
    return repository.post('identity/bank/flutterwave', body);
  }

  @override
  Future<void> reconcile(CancelToken cancel) async {
    _bind(cancel);
    await repository.post('identity/reconcile', {});
  }
}
