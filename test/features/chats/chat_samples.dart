import 'package:bonde/features/chats/data/chat_models.dart';

ChatProduct product({
  String id = 'item-1',
  String title = 'Sony WH-1000XM5',
  String merchant = 'Amazon',
  String decision = 'PENDING',
}) => ChatProduct(
  id: id,
  title: title,
  merchant: merchant,
  amount: '349.00',
  currency: 'USD',
  authorizedLimit: '350.00',
  specifications: const {'Color': 'Silver', 'Battery life': 'Up to 30 hours'},
  approvalId: 'approval-1',
  decision: decision,
);
ChatMessage assistant({List<ChatProduct>? items}) => ChatMessage(
  id: 'assistant-1',
  role: 'ASSISTANT',
  text: 'I found options within your limit.',
  createdAt: DateTime(2026, 10, 15, 10),
  items: items ?? [product()],
);
ChatMessage user() => ChatMessage(
  id: 'user-1',
  role: 'USER',
  text: 'Find headphones',
  createdAt: DateTime(2026, 10, 15, 9),
);
