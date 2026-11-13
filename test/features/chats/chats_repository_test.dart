import 'dart:convert';

import 'package:bonde/core/errors/api_failure.dart';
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
  test(
    'sourced discovery results and subscription quotes preserve their server references',
    () {
      final data = message();
      data['content'] = jsonEncode({
        'version': 1,
        'text': 'Review an option',
        'items': <dynamic>[],
        'discoveries': [
          {
            'id': 'source-1',
            'title': 'Headphones',
            'url': 'https://shop.example/item',
            'priceVerified': false,
          },
        ],
        'serviceQuotes': [
          {'id': 'quote-1', 'total': '1000.00'},
        ],
      });
      final parsed = ChatMessage.fromJson(data);
      expect(parsed.discoveries.single['id'], 'source-1');
      expect(parsed.serviceQuotes.single['id'], 'quote-1');
      expect(parsed.items, isEmpty);
    },
  );
  test(
    'a lost submission reuses its request key while a new message gets a new key',
    () async {
      final api = Api();
      final repo = ChatsRepository(api);
      final keys = <String>[];
      when(
        () => api.post<Map<String, dynamic>>(
          '/chats/chat-1/turns',
          data: any(named: 'data'),
          showProcessing: false,
        ),
      ).thenAnswer((call) async {
        final payload = call.namedArguments[#data] as Map<String, dynamic>;
        keys.add(payload['requestKey'] as String);
        if (keys.length == 1) {
          throw const ApiFailure(
            kind: FailureKind.network,
            message: 'Lost connection',
          );
        }
        return response({
          'id': 'turn-1',
          'message': {
            'id': 'user-1',
            'role': 'USER',
            'content': 'Find headphones',
            'createdAt': '2026-11-04T10:00:00Z',
          },
        });
      });
      when(() => api.get<Map<String, dynamic>>(any())).thenThrow(
        const ApiFailure(
          kind: FailureKind.business,
          statusCode: 404,
          message: 'Not found',
        ),
      );
      await expectLater(
        repo.send('chat-1', 'Find headphones'),
        throwsA(isA<ApiFailure>()),
      );
      await repo.send('chat-1', 'Find headphones');
      await repo.send('chat-1', 'Find headphones');
      expect(keys[0], keys[1]);
      expect(keys[2], isNot(keys[1]));
    },
  );
  test('response retry targets an existing user message ID', () async {
    final api = Api();
    final actual = ChatsRepository(api);
    when(
      () => api.post<Map<String, dynamic>>(
        '/chats/chat-1/respond',
        data: any(named: 'data'),
        showProcessing: false,
      ),
    ).thenAnswer((_) async => response(message()));
    await actual.respond('chat-1', 'user-1');
    verify(
      () => api.post<Map<String, dynamic>>(
        '/chats/chat-1/respond',
        data: {'messageId': 'user-1'},
        showProcessing: false,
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
