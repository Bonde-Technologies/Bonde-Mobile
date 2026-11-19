import 'package:bonde/features/cards/data/card_access.dart';
import 'package:bonde/features/cards/data/card_models.dart';

/// Sample cards and card sub-resources shared across the cards test suites.

CardDto sampleCard({
  String id = 'card_1',
  String last4 = '4242',
  String? brand = 'Visa',
  String nickname = 'Weekend spending',
  CardStatus status = CardStatus.active,
  String totalSpent = '2500.00',
  String? monthlyLimit = '20000.00',
  String? maxSpendLimit,
  DateTime? expirationDate,
  String? externalReferenceId,
}) => CardDto(
  id: id,
  cardNumberLast4: last4,
  cardType: 'virtual',
  brand: brand,
  status: status,
  nickname: nickname,
  maxSpendLimit: maxSpendLimit,
  monthlyLimit: monthlyLimit,
  totalSpent: totalSpent,
  monthlySpent: totalSpent,
  balance: '5000.00',
  expirationType: 'monthly',
  expirationDate: expirationDate,
  externalReferenceId: externalReferenceId,
  createdAt: DateTime.utc(2026, 6, 1),
  updatedAt: DateTime.utc(2026, 9, 12),
);

CardLockDto sampleLock({
  String id = 'lock_1',
  CardLockType lockType = CardLockType.selfDestruct,
  bool isActive = true,
  Map<String, dynamic> config = const <String, dynamic>{},
}) => CardLockDto(
  id: id,
  cardId: 'card_1',
  lockType: lockType,
  config: config,
  isActive: isActive,
  createdAt: DateTime.utc(2026, 9, 12),
);

CardMerchantDto sampleMerchant({
  String id = 'merchant_1',
  String merchantName = 'Google',
}) => CardMerchantDto(
  id: id,
  cardId: 'card_1',
  merchantName: merchantName,
  merchantCode: null,
  createdAt: DateTime.utc(2026, 9, 12),
);

CardCategoryDto sampleCategory({
  String id = 'category_1',
  CardRestrictedCategory category = CardRestrictedCategory.travelHotel,
  bool isAllowed = true,
}) => CardCategoryDto(
  id: id,
  cardId: 'card_1',
  category: category,
  isAllowed: isAllowed,
  createdAt: DateTime.utc(2026, 9, 12),
);

CardHistoryDto sampleHistory({
  String id = 'history_1',
  String event = 'update',
}) => CardHistoryDto(
  id: id,
  cardId: 'card_1',
  event: event,
  changes: const <String, dynamic>{'nickname': 'Weekend spending'},
  createdAt: DateTime.utc(2026, 9, 12),
);

CardTransaction sampleTransaction({
  String id = 'txn_1',
  CardTransactionType type = CardTransactionType.payment,
  CardTransactionStatus status = CardTransactionStatus.success,
  CardApprovalStatus approvalStatus = CardApprovalStatus.approved,
  String amount = '14.00',
  String currency = 'NGN',
  String? description = 'Spotify',
  DateTime? createdAt,
}) => CardTransaction(
  id: id,
  type: type,
  status: status,
  approvalStatus: approvalStatus,
  amount: amount,
  currency: currency,
  createdAt: createdAt ?? DateTime.utc(2026, 9, 12, 14, 30),
  description: description,
);

/// A `CardDto` JSON body as `/api/cards/:id` returns it.
Map<String, dynamic> cardJson({
  String id = 'card_1',
  String last4 = '4242',
  String? brand = 'Visa',
  String status = 'ACTIVE',
  String? nickname = 'Weekend spending',
  String? maxSpendLimit,
  String? monthlyLimit = '20000.00',
  String totalSpent = '2500.00',
  String? expirationDate,
  String? externalReferenceId,
}) => <String, dynamic>{
  'id': id,
  'userId': 'user_1',
  'providerId': 'provider_1',
  'cardNumberLast4': last4,
  'cardType': 'virtual',
  'status': status,
  'nickname': nickname,
  'maxSpendLimit': maxSpendLimit,
  'monthlyLimit': monthlyLimit,
  'totalSpent': totalSpent,
  'monthlySpent': totalSpent,
  'balance': '5000.00',
  'expirationType': 'monthly',
  'expirationDate': expirationDate,
  'externalReferenceId': externalReferenceId,
  'createdAt': '2026-06-01T00:00:00.000Z',
  'updatedAt': '2026-09-12T00:00:00.000Z',
};

/// A `CardLockDto` JSON body as `/api/cards/:id/locks` returns it.
Map<String, dynamic> lockJson({
  String id = 'lock_1',
  String lockType = 'SELF_DESTRUCT',
  Map<String, dynamic>? config,
  bool isActive = true,
}) => <String, dynamic>{
  'id': id,
  'cardId': 'card_1',
  'lockType': lockType,
  'config': config ?? const <String, dynamic>{},
  'isActive': isActive,
  'createdAt': '2026-09-12T00:00:00.000Z',
};

/// A `CardMerchantDto` JSON body as `/api/cards/:id/merchants` returns it.
Map<String, dynamic> merchantJson({
  String id = 'merchant_1',
  String merchantName = 'Google',
}) => <String, dynamic>{
  'id': id,
  'cardId': 'card_1',
  'merchantName': merchantName,
  'merchantCode': null,
  'createdAt': '2026-09-12T00:00:00.000Z',
};

/// A `CardCategoryDto` JSON body as `/api/cards/:id/categories` returns it.
Map<String, dynamic> categoryJson({
  String id = 'category_1',
  String category = 'TRAVEL_HOTEL',
  bool isAllowed = true,
}) => <String, dynamic>{
  'id': id,
  'cardId': 'card_1',
  'category': category,
  'isAllowed': isAllowed,
  'createdAt': '2026-09-12T00:00:00.000Z',
};

/// A `CardHistoryDto` JSON body as `/api/cards/:id/history` returns it.
Map<String, dynamic> historyJson({
  String id = 'history_1',
  String event = 'update',
}) => <String, dynamic>{
  'id': id,
  'cardId': 'card_1',
  'event': event,
  'changes': const <String, dynamic>{'nickname': 'Weekend spending'},
  'createdAt': '2026-09-12T00:00:00.000Z',
};

/// A `CardTransaction` JSON body as `/api/cards/:id/transactions` returns it.
Map<String, dynamic> transactionJson({
  String id = 'txn_1',
  String type = 'PAYMENT',
  String status = 'SUCCESS',
  String approvalStatus = 'APPROVED',
  String amount = '14.00',
  String currency = 'NGN',
  String? description = 'Spotify',
}) => <String, dynamic>{
  'id': id,
  'userId': 'user_1',
  'walletId': 'wallet_1',
  'cardId': 'card_1',
  'chatId': null,
  'type': type,
  'status': status,
  'approvalStatus': approvalStatus,
  'amount': amount,
  'currency': currency,
  'description': description,
  'metadata': null,
  'frequency': 'ONE_TIME',
  'isRecurring': false,
  'recurrenceEndDate': null,
  'nextOccurrenceDate': null,
  'thresholdWarning': false,
  'approvalNotes': null,
  'approvedAt': null,
  'createdAt': '2026-09-12T14:30:00.000Z',
  'updatedAt': '2026-09-12T14:30:00.000Z',
};

const sampleCreationAccess = CardCreationAccess(
  configured: true,
  customerReady: true,
  plan: 'FREE',
  standardActive: 0,
  ruleBasedActive: 0,
  standardLimit: 1,
  ruleBasedLimit: 2,
  canCreateStandard: true,
  canCreateRuleBased: true,
);
