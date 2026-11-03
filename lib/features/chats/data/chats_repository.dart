import '../../../core/constants/endpoints.dart';
import '../../../core/network/api_client.dart';
import 'chat_models.dart';

class ChatsRepository {
  ChatsRepository(this.api);
  final ApiClient api;
  Future<List<ChatSummary>> history({String? query}) async {
    final items = <ChatSummary>[];
    for (var page = 1; ; page++) {
      final data = (await api.get<Map<String, dynamic>>(
        Endpoints.chats,
        queryParameters: {
          'page': page,
          'pageSize': 100,
          if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
        },
      )).data!;
      final rows = data['items'] as List<dynamic>;
      items.addAll(
        rows.map((item) => ChatSummary.fromJson(item as Map<String, dynamic>)),
      );
      if (rows.length < 100 ||
          items.length >= (data['total'] as num? ?? double.infinity)) {
        break;
      }
    }
    return items;
  }

  Future<String> create(String query) async =>
      (await api.post<Map<String, dynamic>>(
            Endpoints.chats,
            data: {
              'title': query.length > 255 ? query.substring(0, 255) : query,
            },
          )).data!['id']
          as String;
  Future<List<ChatMessage>> messages(String chatId) async {
    final items = <ChatMessage>[];
    for (var page = 1; ; page++) {
      final data = (await api.get<Map<String, dynamic>>(
        Endpoints.chatMessages(chatId),
        queryParameters: {'page': page, 'pageSize': 100},
      )).data!;
      final rows = data['items'] as List<dynamic>;
      items.addAll(
        rows.map((item) => ChatMessage.fromJson(item as Map<String, dynamic>)),
      );
      if (rows.length < 100 ||
          items.length >= (data['total'] as num? ?? double.infinity)) {
        break;
      }
    }
    return items
        .where(
          (message) => message.role == 'USER' || message.role == 'ASSISTANT',
        )
        .toList();
  }

  Future<ChatMessage> send(String chatId, String text) async =>
      ChatMessage.fromJson(
        (await api.post<Map<String, dynamic>>(
          Endpoints.chatMessages(chatId),
          data: {'content': text},
        )).data!,
      );
  Future<ChatMessage> respond(String chatId, String messageId) async =>
      ChatMessage.fromJson(
        (await api.post<Map<String, dynamic>>(
          Endpoints.chatRespond(chatId),
          data: {'messageId': messageId},
        )).data!,
      );
  Future<void> decide(
    String chatId,
    String messageId,
    String itemId, {
    required bool approve,
  }) async {
    await api.post<Map<String, dynamic>>(
      Endpoints.chatItemDecision(chatId, messageId, itemId),
      data: {'decision': approve ? 'APPROVED' : 'DECLINED'},
    );
  }

  Future<Map<String, dynamic>> paymentInstructions(
    String chatId,
    String messageId,
    String itemId,
  ) async => (await api.get<Map<String, dynamic>>(
    Endpoints.chatPayment(chatId, messageId, itemId),
  )).data!;

  /// Attaches a one-time delivery address to an approved purchase without
  /// saving it to the profile's address book.
  Future<void> setItemDeliveryAddress(
    String chatId,
    String messageId,
    String itemId,
    Map<String, dynamic> address,
  ) async {
    await api.put<dynamic>(
      Endpoints.chatItemDeliveryAddress(chatId, messageId, itemId),
      data: address,
    );
  }
}
