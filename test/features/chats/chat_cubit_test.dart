import 'dart:async';

import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/features/chats/data/chat_models.dart';
import 'package:bonde/features/chats/data/chats_repository.dart';
import 'package:bonde/features/chats/presentation/chat_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'chat_samples.dart';

class Repo extends Mock implements ChatsRepository {}

void main() {
  late Repo repo;
  late ChatCubit cubit;
  setUp(() {
    repo = Repo();
    when(
      repo.credits,
    ).thenAnswer((_) async => {'total': 100, 'spendable': 100});
    cubit = ChatCubit(repo);
  });
  tearDown(() async => cubit.close());
  test(
    'shows the message before credit, chat creation and send requests complete',
    () async {
      final credits = Completer<Map<String, dynamic>>();
      final created = Completer<String>();
      final saved = Completer<ChatMessage>();
      final reply = Completer<ChatMessage>();
      when(repo.credits).thenAnswer((_) => credits.future);
      when(() => repo.create(any())).thenAnswer((_) => created.future);
      when(() => repo.send('chat-1', any())).thenAnswer((_) => saved.future);
      when(
        () => repo.respond('chat-1', 'user-1'),
      ).thenAnswer((_) => reply.future);
      final sending = cubit.send('Find headphones');
      expect(cubit.state.messages.single.text, 'Find headphones');
      final localId = cubit.state.messages.single.id;
      expect(cubit.state.unsentMessageIds, contains(localId));
      expect(cubit.state.sending, isTrue);
      credits.complete({'total': 100});
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.messages.single.id, localId);
      created.complete('chat-1');
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.messages.single.id, localId);
      saved.complete(user());
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.messages.single.id, 'user-1');
      expect(cubit.state.unsentMessageIds, isEmpty);
      reply.complete(assistant());
      await sending;
      expect(cubit.state.messages, hasLength(2));
    },
  );
  test(
    'retains a failed unsaved message and retries it without duplicate bubbles',
    () async {
      when(() => repo.create(any())).thenAnswer((_) async => 'chat-1');
      when(() => repo.send('chat-1', any())).thenThrow(
        const ApiFailure(kind: FailureKind.server, message: 'Send failed'),
      );
      await cubit.send('Find headphones');
      final localId = cubit.state.messages.single.id;
      expect(cubit.state.failedMessageId, localId);
      expect(cubit.state.unsentMessageIds, contains(localId));
      expect(cubit.state.sending, isFalse);
      when(() => repo.send('chat-1', any())).thenAnswer((_) async => user());
      when(
        () => repo.respond('chat-1', 'user-1'),
      ).thenAnswer((_) async => assistant());
      await cubit.retry();
      expect(cubit.state.messages.map((message) => message.id), [
        'user-1',
        'assistant-1',
      ]);
      expect(cubit.state.unsentMessageIds, isEmpty);
      expect(cubit.state.failedMessageId, isNull);
      verify(() => repo.create(any())).called(1);
    },
  );
  test(
    'initial query creates a chat, persists the user message and appends the actual response',
    () async {
      when(
        () => repo.create('Find headphones'),
      ).thenAnswer((_) async => 'chat-1');
      when(
        () => repo.send('chat-1', 'Find headphones'),
      ).thenAnswer((_) async => user());
      when(
        () => repo.respond('chat-1', 'user-1'),
      ).thenAnswer((_) async => assistant());
      await cubit.send(' Find headphones ');
      expect(cubit.state.chatId, 'chat-1');
      expect(cubit.state.messages, hasLength(2));
      expect(cubit.state.messages.last.items, hasLength(1));
      expect(cubit.state.sending, isFalse);
    },
  );
  test(
    'retry generates only the missing response without duplicating a user message',
    () async {
      when(() => repo.create(any())).thenAnswer((_) async => 'chat-1');
      when(() => repo.send('chat-1', any())).thenAnswer((_) async => user());
      when(() => repo.respond('chat-1', 'user-1')).thenThrow(
        const ApiFailure(
          kind: FailureKind.server,
          message: 'AI service unavailable',
        ),
      );
      await cubit.send('Find headphones');
      expect(cubit.state.failedMessageId, 'user-1');
      expect(cubit.state.messages, hasLength(1));
      when(
        () => repo.respond('chat-1', 'user-1'),
      ).thenAnswer((_) async => assistant());
      await cubit.retry();
      expect(cubit.state.messages, hasLength(2));
      verify(() => repo.send('chat-1', 'Find headphones')).called(1);
      expect(cubit.state.failedMessageId, isNull);
    },
  );
  test(
    'exhausted credits block new chat and a confirmed top-up restores access',
    () async {
      var total = 0;
      when(repo.credits).thenAnswer((_) async => {'total': total});
      await cubit.send('Find headphones');
      expect(cubit.state.canChat, isFalse);
      verifyNever(() => repo.create(any()));
      total = 10;
      await cubit.refreshCredits();
      expect(cubit.state.canChat, isTrue);
      expect(cubit.state.remainingCredits, 10);
    },
  );
  test(
    'a completed final-credit reply remains visible while further messages are blocked',
    () async {
      var total = 1;
      when(repo.credits).thenAnswer((_) async => {'total': total});
      when(() => repo.create(any())).thenAnswer((_) async => 'chat-1');
      when(() => repo.send('chat-1', any())).thenAnswer((_) async => user());
      when(() => repo.respond('chat-1', 'user-1')).thenAnswer((_) async {
        total = 0;
        return assistant();
      });
      await cubit.send('Find headphones');
      expect(cubit.state.messages, hasLength(2));
      expect(cubit.state.canChat, isFalse);
      await cubit.send('Find another item');
      verify(() => repo.send('chat-1', any())).called(1);
    },
  );
  test('empty sends do not create a conversation', () async {
    await cubit.send('  ');
    verifyNever(() => repo.create(any()));
  });
  test('purchase decision errors leave the item pending', () async {
    await cubit.close();
    cubit = ChatCubit(repo, chatId: 'chat-1');
    when(() => repo.messages('chat-1')).thenAnswer((_) async => [assistant()]);
    await cubit.load();
    when(
      () => repo.decide('chat-1', 'assistant-1', 'item-1', approve: true),
    ).thenThrow(
      const ApiFailure(kind: FailureKind.business, message: 'Price changed'),
    );
    expect(await cubit.decide(assistant(), product(), approve: true), isFalse);
    expect(cubit.state.messages.single.items.single.pending, isTrue);
    expect(cubit.state.error, 'Price changed');
  });
}
