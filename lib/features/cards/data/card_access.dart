import 'card_models.dart';

class CardCreationAccess {
  const CardCreationAccess({
    required this.plan,
    required this.standardActive,
    required this.ruleBasedActive,
    required this.canCreateStandard,
    required this.canCreateRuleBased,
    this.standardLimit,
    this.ruleBasedLimit,
    this.subscriptionExpired = false,
    this.retained = false,
    this.configured = false,
    this.customerReady = false,
    this.issueFee = '0.00',
  });
  factory CardCreationAccess.fromJson(Map<String, dynamic> json) {
    final standard = json['standard'] as Map<String, dynamic>;
    final rules = json['ruleBased'] as Map<String, dynamic>;
    return CardCreationAccess(
      plan: json['plan'] as String,
      standardActive: standard['active'] as int,
      ruleBasedActive: rules['active'] as int,
      standardLimit: standard['limit'] as int?,
      ruleBasedLimit: rules['limit'] as int?,
      canCreateStandard: json['canCreateStandard'] as bool,
      canCreateRuleBased: json['canCreateRuleBased'] as bool,
      subscriptionExpired: json['subscriptionExpired'] == true,
      retained: json['retained'] == true,
      configured: json['configured'] == true,
      customerReady: json['customerReady'] == true,
      issueFee: json['issueFee'] as String? ?? '0.00',
    );
  }
  final String plan;
  final bool configured, customerReady;
  final String issueFee;
  final int standardActive, ruleBasedActive;
  final int? standardLimit, ruleBasedLimit;
  final bool canCreateStandard,
      canCreateRuleBased,
      subscriptionExpired,
      retained;
  int get totalActive => standardActive + ruleBasedActive;
  bool blocks(CardVariant variant) => variant == CardVariant.standard
      ? !canCreateStandard
      : !canCreateRuleBased;
}

class CardAvailability {
  const CardAvailability(this.reason);
  factory CardAvailability.fromJson(Map<String, dynamic> json) =>
      CardAvailability(json['reason'] as String);
  final String reason;
  bool get needsAttention => const {
    'EXPIRED',
    'USAGE_LIMIT',
    'USAGE_RESERVED',
    'CONTROL_REVIEW',
    'RETIRED',
    'CLOSED',
    'MERCHANT_SETUP',
    'BUDGET_LIMIT',
  }.contains(reason);
}
