import 'package:bonde/features/approvals/data/approval_item.dart';

/// Sample approvals shared across the approvals test suites.
ApprovalItem sampleApproval({
  String id = 'approval_1',
  ApprovalStatus status = ApprovalStatus.pending,
  String description = 'Google Play',
  String amount = '15.00',
  String currency = 'NGN',
  ApprovalFrequency frequency = ApprovalFrequency.oneTime,
  bool isRecurring = false,
  DateTime? renewalDate,
  bool thresholdWarning = false,
  String? notes,
  String? cardId = 'card_1',
  DateTime? approvalExpiresAt,
}) => ApprovalItem(
  id: id,
  transactionId: 'txn_1',
  status: status,
  notes: notes,
  createdAt: DateTime.utc(2026, 9, 12, 10),
  transactionDescription: description,
  transactionType: ApprovalTransactionType.payment,
  amount: amount,
  currency: currency,
  frequency: frequency,
  isRecurring: isRecurring,
  nextOccurrenceDate: isRecurring ? renewalDate : null,
  thresholdWarning: thresholdWarning,
  cardNumberLast4: '4829',
  cardType: 'virtual',
  cardCreatedAt: DateTime.utc(2026, 6, 1),
  cardTotalSpent: '120.00',
  cardId: cardId,
  approvalExpiresAt: approvalExpiresAt,
);

/// A nested transaction/card JSON body as `/api/approvals/:id` returns it.
Map<String, dynamic> approvalJson({
  String id = 'approval_1',
  String status = 'PENDING',
}) => <String, dynamic>{
  'id': id,
  'transactionId': 'txn_1',
  'status': status,
  'notes': 'Brand kit',
  'createdAt': '2026-09-12T10:00:00.000Z',
  'transaction': <String, dynamic>{
    'description': 'Apple Music',
    'type': 'PAYMENT',
    'amount': '14.00',
    'currency': 'NGN',
    'frequency': 'MONTHLY',
    'isRecurring': true,
    'nextOccurrenceDate': '2026-10-01T00:00:00.000Z',
    'thresholdWarning': false,
    'createdAt': '2026-09-12T09:00:00.000Z',
  },
  'card': <String, dynamic>{
    'cardNumberLast4': '4829',
    'cardType': 'virtual',
    'createdAt': '2026-06-01T00:00:00.000Z',
    'totalSpent': '120.00',
  },
};
