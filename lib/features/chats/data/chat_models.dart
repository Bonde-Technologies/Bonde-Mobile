import 'dart:convert';
import '../../../core/utils/money_formatter.dart';
import 'payment_preview.dart';

class ChatSummary {
  const ChatSummary({
    required this.id,
    required this.title,
    required this.updatedAt,
  });
  factory ChatSummary.fromJson(Map<String, dynamic> json) => ChatSummary(
    id: json['id'] as String,
    title: json['title'] as String? ?? 'New chat',
    updatedAt: DateTime.parse(json['updatedAt'] as String),
  );
  final String id;
  final String title;
  final DateTime updatedAt;
}

class ChatProduct {
  const ChatProduct({
    required this.id,
    required this.title,
    required this.merchant,
    required this.amount,
    required this.currency,
    this.requiresDelivery,
    this.authorizedLimit,
    this.imageUrl,
    this.approvalId,
    this.specifications = const {},
    this.decision = 'PENDING',
    this.preview,
  });
  factory ChatProduct.fromJson(Map<String, dynamic> json) {
    final amount = json['amount'] as String;
    if (!RegExp(r'^\d{1,13}(\.\d{1,2})?$').hasMatch(amount)) {
      throw const FormatException('Invalid item amount');
    }
    return ChatProduct(
      id: json['id'] as String,
      title: json['title'] as String,
      merchant: json['merchant'] as String,
      amount: amount,
      currency: json['currency'] as String,
      requiresDelivery: json['requiresDelivery'] as bool?,
      authorizedLimit: json['authorizedLimit'] as String?,
      imageUrl: json['imageUrl'] as String?,
      approvalId: json['approvalId'] as String?,
      specifications: Map<String, String>.from(
        json['specifications'] as Map? ?? const <String, String>{},
      ),
      decision: json['decision'] as String? ?? 'PENDING',
      preview: json['preview'] == null
          ? null
          : PaymentPreview.fromJson(json['preview'] as Map<String, dynamic>),
    );
  }
  final String id, title, merchant, amount, currency, decision;
  final String? authorizedLimit, imageUrl, approvalId;
  final Map<String, String> specifications;
  final PaymentPreview? preview;
  final bool? requiresDelivery;
  ChatProduct withDecision(String decision) => ChatProduct(
    id: id,
    title: title,
    merchant: merchant,
    amount: amount,
    currency: currency,
    requiresDelivery: requiresDelivery,
    authorizedLimit: authorizedLimit,
    imageUrl: imageUrl,
    approvalId: approvalId,
    specifications: specifications,
    decision: decision,
    preview: preview,
  );
  String get price => chatMoney(amount, currency);
  bool get pending => decision == 'PENDING';
}

String chatMoney(String amount, String currency) => MoneyFormatter.format(
  amount,
  prefix: switch (currency) {
    'USD' => r'$',
    'EUR' => '€',
    'GBP' => '£',
    _ => MoneyFormatter.prefixFor(currency),
  },
);

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.role,
    required this.text,
    required this.createdAt,
    this.items = const [],
    this.discoveries = const [],
    this.serviceQuotes = const [],
  });
  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    final role = json['role'] as String;
    final content = json['content'] as String;
    var text = content;
    var items = <ChatProduct>[];
    var discoveries = <Map<String, dynamic>>[];
    var serviceQuotes = <Map<String, dynamic>>[];
    if (role == 'ASSISTANT') {
      Object? decoded;
      try {
        decoded = jsonDecode(content);
      } on FormatException {
        decoded = null;
      }
      if (decoded is Map<String, dynamic> && decoded['version'] == 1) {
        try {
          text = decoded['text'] as String;
          discoveries = (decoded['discoveries'] as List? ?? [])
              .map((row) => Map<String, dynamic>.from(row as Map))
              .toList();
          serviceQuotes = (decoded['serviceQuotes'] as List? ?? [])
              .map((row) => Map<String, dynamic>.from(row as Map))
              .toList();
          items = (decoded['items'] as List<dynamic>)
              .map((item) => ChatProduct.fromJson(item as Map<String, dynamic>))
              .toList();
        } catch (_) {
          text =
              'This response could not be displayed. Please request another response.';
          items = [];
          discoveries = [];
          serviceQuotes = [];
        }
      }
    }
    return ChatMessage(
      id: json['id'] as String,
      role: role,
      text: text,
      items: items,
      discoveries: discoveries,
      serviceQuotes: serviceQuotes,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
  ChatMessage withDecision(String itemId, String decision) => ChatMessage(
    id: id,
    role: role,
    text: text,
    createdAt: createdAt,
    discoveries: discoveries,
    serviceQuotes: serviceQuotes,
    items: items
        .map((item) => item.id == itemId ? item.withDecision(decision) : item)
        .toList(),
  );
  final String id, role, text;
  final DateTime createdAt;
  final List<ChatProduct> items;
  final List<Map<String, dynamic>> discoveries, serviceQuotes;
}
