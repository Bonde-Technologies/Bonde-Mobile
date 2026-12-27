import 'dart:convert';
import 'package:bonde/core/utils/money_formatter.dart';
import 'payment_preview.dart';
import 'subscription_catalog.dart';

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

class ChatFile {
  const ChatFile({
    required this.id,
    required this.name,
    required this.contentType,
    required this.size,
  });
  factory ChatFile.fromJson(Map<String, dynamic> json) => ChatFile(
    id: json['id'] as String,
    name: json['name'] as String,
    contentType: json['contentType'] as String,
    size: (json['size'] as num).toInt(),
  );
  final String id, name, contentType;
  final int size;
}

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.role,
    required this.text,
    required this.createdAt,
    this.items = const [],
    this.discoveries = const [],
    this.serviceQuotes = const [],
    this.subscriptions = const [],
    this.files = const [],
  });
  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    final role = json['role'] as String;
    final content = json['content'] as String;
    var text = content;
    var items = <ChatProduct>[];
    var discoveries = <Map<String, dynamic>>[];
    var serviceQuotes = <Map<String, dynamic>>[];
    var subscriptions = <ChatSubscription>[];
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
          subscriptions = (decoded['subscriptions'] as List? ?? [])
              .map(
                (row) => ChatSubscription.fromJson(
                  Map<String, dynamic>.from(row as Map),
                ),
              )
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
          subscriptions = [];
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
      subscriptions: subscriptions,
      files: (json['files'] as List? ?? [])
          .map((f) => ChatFile.fromJson(Map<String, dynamic>.from(f as Map)))
          .toList(),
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
    subscriptions: subscriptions,
    files: files,
    items: items
        .map((item) => item.id == itemId ? item.withDecision(decision) : item)
        .toList(),
  );
  final String id, role, text;
  final DateTime createdAt;
  final List<ChatProduct> items;
  final List<Map<String, dynamic>> discoveries, serviceQuotes;
  final List<ChatSubscription> subscriptions;
  final List<ChatFile> files;
}

class ChatSubscription {
  const ChatSubscription({
    required this.id,
    required this.serviceId,
    required this.countryCode,
    required this.intent,
  });
  factory ChatSubscription.fromJson(Map<String, dynamic> json) {
    final card = ChatSubscription(
      id: json['id'] as String,
      serviceId: json['serviceId'] as String,
      countryCode: json['countryCode'] as String,
      intent: json['intent'] as String,
    );
    if (!subscriptionServices.containsKey(card.serviceId) ||
        !['NEW', 'RENEW'].contains(card.intent) ||
        !RegExp(r'^[A-Z]{2}$').hasMatch(card.countryCode) ||
        card.id.isEmpty ||
        json['checkoutUrl'] != card.checkoutUrl ||
        json['priceStatus'] != 'CHECK_AT_CHECKOUT' ||
        json['activationStatus'] != 'UNVERIFIED') {
      throw const FormatException('Invalid subscription assistance');
    }
    return card;
  }
  final String id, serviceId, countryCode, intent;
  SubscriptionService get service =>
      subscriptionServices[serviceId] ??
      (throw const FormatException('Unsupported subscription service'));
  String get name => service.name;
  String get checkoutUrl =>
      intent == 'NEW' ? service.signupUrl : service.accountUrl;
  String get handoffNote => service.handoffNote;
}
