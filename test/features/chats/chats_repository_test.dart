import 'dart:convert';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/features/chats/data/chat_models.dart';
import 'package:bonde/features/chats/data/chats_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class Api extends Mock implements ApiClient {}

Response<T> response<T>(T data) => Response<T>(
  requestOptions: RequestOptions(path: ''),
  data: data,
);
Map<String, dynamic> message({String role = 'ASSISTANT'}) => {
  'id': 'message-1',
  'role': role,
  'createdAt': '2026-10-15T10:00:00Z',
  'content': jsonEncode({
    'version': 1,
    'text': 'Found results',
    'items': [
      {
        'id': 'item-1',
        'title': 'Headphones',
        'merchant': 'Amazon',
        'amount': '349.00',
        'currency': 'USD',
      },
    ],
  }),
};
void main() {
  test('only assistant messages render structured product results', () {
    expect(ChatMessage.fromJson(message()).items, hasLength(1));
    expect(ChatMessage.fromJson(message(role: 'USER')).items, isEmpty);
  });
  test('malformed structured responses cannot render actionable cards', () {
    final data = message();
    data['content'] = jsonEncode({
      'version': 1,
      'text': 'broken',
      'items': [
        {'id': 'x', 'amount': 'invalid'},
      ],
    });
    expect(ChatMessage.fromJson(data).items, isEmpty);
  });
  test('response retry targets an existing user message ID', () async {
    final api = Api();
    final actual = ChatsRepository(api);
    when(
      () => api.post<Map<String, dynamic>>(
        '/chats/chat-1/respond',
        data: any(named: 'data'),
      ),
    ).thenAnswer((_) async => response(message()));
    await actual.respond('chat-1', 'user-1');
    verify(
      () => api.post<Map<String, dynamic>>(
        '/chats/chat-1/respond',
        data: {'messageId': 'user-1'},
      ),
    ).called(1);
  });
  test(
    'purchase decisions send only the server-owned IDs and decision',
    () async {
      final api = Api();
      final repo = ChatsRepository(api);
      when(
        () => api.post<Map<String, dynamic>>(
          '/chats/chat-1/messages/message-1/items/item-1/decision',
          data: any(named: 'data'),
        ),
      ).thenAnswer((_) async => response({'decision': 'APPROVED'}));
      await repo.decide('chat-1', 'message-1', 'item-1', approve: true);
      verify(
        () => api.post<Map<String, dynamic>>(
          '/chats/chat-1/messages/message-1/items/item-1/decision',
          data: {'decision': 'APPROVED'},
        ),
      ).called(1);
    },
  );
}
