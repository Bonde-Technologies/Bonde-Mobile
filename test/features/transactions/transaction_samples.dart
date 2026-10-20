import 'package:bonde/features/transactions/data/transaction_record.dart';

Map<String, dynamic> transactionJson({
  String id = 'transaction-1',
  String type = 'PAYMENT',
  String status = 'SUCCESS',
  String approval = 'APPROVED',
  String description = 'Selected purchase',
  Map<String, dynamic> metadata = const {},
}) => {
  'id': id,
  'type': type,
  'status': status,
  'approvalStatus': approval,
  'amount': '5000.00',
  'currency': 'NGN',
  'createdAt': '2026-10-16T13:30:00Z',
  'description': description,
  'metadata': metadata,
};
TransactionRecord transaction({
  String id = 'transaction-1',
  String status = 'SUCCESS',
  String approval = 'APPROVED',
  String description = 'Selected purchase',
}) => TransactionRecord.fromJson(
  transactionJson(
    id: id,
    status: status,
    approval: approval,
    description: description,
  ),
);
