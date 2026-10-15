class ChatCheckout {
  const ChatCheckout({
    required this.transactionId,
    required this.status,
    required this.method,
    required this.amount,
    required this.currency,
    required this.merchant,
    this.cardId,
    this.cardLast4,
    this.reference,
    this.completedAt,
    this.oneTimeClosed = false,
  });
  factory ChatCheckout.fromJson(Map<String, dynamic> json) => ChatCheckout(
    transactionId: json['transactionId'] as String,
    status: json['status'] as String,
    method: json['method'] as String,
    amount: json['amount'] as String,
    currency: json['currency'] as String,
    merchant: json['merchant'] as String,
    cardId: json['cardId'] as String?,
    cardLast4: json['cardLast4'] as String?,
    reference: json['reference'] as String?,
    completedAt: json['completedAt'] == null
        ? null
        : DateTime.parse(json['completedAt'] as String),
    oneTimeClosed: json['oneTimeClosed'] as bool? ?? false,
  );
  final String transactionId, status, method, amount, currency, merchant;
  final String? cardId, cardLast4, reference;
  final DateTime? completedAt;
  final bool oneTimeClosed;
  bool get success => status == 'SUCCESS';
  bool get terminal => success || status == 'FAILED' || status == 'CANCELLED';
}
