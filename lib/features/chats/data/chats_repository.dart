import 'dart:math';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../core/constants/endpoints.dart';
import '../../../core/errors/api_failure.dart';
import '../../../core/network/api_client.dart';
import 'chat_models.dart';

final subscriptionReminderRevision = ValueNotifier<int>(0);

Future<Uint8List> readChatFileBytes(
  Stream<Uint8List> stream, {
  int maxBytes = 5 * 1024 * 1024,
}) async {
  final bytes = BytesBuilder(copy: false);
  await for (final chunk in stream) {
    if (bytes.length + chunk.length > maxBytes) {
      throw const FormatException('Choose a file up to 5 MB.');
    }
    bytes.add(chunk);
  }
  return bytes.takeBytes();
}

class ChatsRepository {
  ChatsRepository(this.api, {Dio? uploadClient})
    : _uploadClient = uploadClient ?? Dio();
  final ApiClient api;
  final Dio _uploadClient;
  Future<void> scheduleSubscriptionReminder(
    String messageId,
    String subscriptionId,
    DateTime dueAt,
  ) async {
    await api.post<Map<String, dynamic>>(
      '/subscription-reminders',
      data: {
        'messageId': messageId,
        'subscriptionId': subscriptionId,
        'dueAt': dueAt.toUtc().toIso8601String(),
      },
    );
    subscriptionReminderRevision.value++;
  }

  Future<List<Map<String, dynamic>>> subscriptionReminders() async =>
      ((await api.get<List<dynamic>>('/subscription-reminders')).data ?? [])
          .map((row) => Map<String, dynamic>.from(row as Map))
          .toList();
  Future<void> cancelSubscriptionReminder(String id) async {
    await api.delete<dynamic>('/subscription-reminders/$id');
    subscriptionReminderRevision.value++;
  }

  final Map<String, Map<String, dynamic>> _turns = {};
  final Map<String, String> _requests = {};
  final Set<String> _failed = {};
  String _key() => List.generate(
    24,
    (_) => Random.secure().nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();

  Future<Map<String, dynamic>> credits() async {
    final summary = (await api.get<Map<String, dynamic>>(
      '/billing/summary',
    )).data!;
    return {
      ...Map<String, dynamic>.from(summary['credits'] as Map),
      'accountPlan': summary['plan'],
      'welcomeAllowance': summary['welcomeAllowance'],
    };
  }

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

  Future<String?> title(String chatId) async =>
      (await api.get<Map<String, dynamic>>('/chats/$chatId')).data?['title']
          as String?;

  Future<String> create(String query) async =>
      (await api.post<Map<String, dynamic>>(
            Endpoints.chats,
            data: {
              'title': query.length > 255 ? query.substring(0, 255) : query,
            },
            showProcessing: false,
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

  Future<ChatMessage> send(String chatId, String text) =>
      _send(chatId, text, const []);
  Future<ChatMessage> sendFiles(
    String chatId,
    String text,
    List<ChatFile> files,
  ) => _send(chatId, text, files);
  Future<ChatMessage> _send(
    String chatId,
    String text,
    List<ChatFile> files,
  ) async {
    final identity = '$chatId:$text:${files.map((f) => f.id).join(',')}';
    final requestKey = _requests.putIfAbsent(identity, _key);
    final payload = {
      'content': text,
      'requestKey': requestKey,
      if (files.isNotEmpty) 'fileIds': files.map((f) => f.id).toList(),
    };
    Map<String, dynamic> turn;
    try {
      turn = (await api.post<Map<String, dynamic>>(
        '/chats/$chatId/turns',
        data: payload,
        showProcessing: false,
      )).data!;
    } on ApiFailure catch (error) {
      if (!error.isNetwork && error.kind != FailureKind.timeout) rethrow;
      try {
        turn = (await api.get<Map<String, dynamic>>(
          '/chats/$chatId/turns/requests/$requestKey',
        )).data!;
      } catch (_) {
        throw error;
      }
    }
    final message = ChatMessage.fromJson(
      turn['message'] as Map<String, dynamic>,
    );
    _turns[message.id] = {...turn, 'payload': payload, 'text': text};
    _requests.remove(identity);
    return message;
  }

  Future<ChatFile> uploadFile(
    String chatId,
    String name,
    String type,
    Uint8List bytes, {
    bool Function()? mayContinue,
    CancelToken? cancelToken,
  }) async {
    void guard() {
      if (!(mayContinue?.call() ?? true)) {
        throw StateError('Attachment action cancelled');
      }
    }

    guard();
    final limit = type == 'audio/mp4' ? 1024 * 1024 : 5 * 1024 * 1024;
    if (bytes.isEmpty || bytes.length > limit) {
      throw const FormatException(
        'File is empty or too large. Images and PDFs can be up to 5 MB.',
      );
    }
    final signed = (await api.post<Map<String, dynamic>>(
      '/chats/$chatId/files/upload-url',
      cancelToken: cancelToken,
      data: {'name': name, 'contentType': type, 'size': bytes.length},
      showProcessing: false,
    )).data!;
    try {
      guard();
      // Signed object uploads never receive the Bonde bearer token.
      await _uploadClient.put<dynamic>(
        signed['uploadUrl'] as String,
        data: Stream.value(bytes),
        cancelToken: cancelToken,
        options: Options(
          headers: {'Content-Type': type, 'Content-Length': bytes.length},
          sendTimeout: const Duration(seconds: 45),
          receiveTimeout: const Duration(seconds: 45),
        ),
      );
      guard();
      final file = (await api.post<Map<String, dynamic>>(
        '/chats/$chatId/files/${signed['id']}/complete',
        cancelToken: cancelToken,
        showProcessing: false,
      )).data!;
      return ChatFile.fromJson(file);
    } catch (_) {
      try {
        if (mayContinue?.call() ?? true) {
          await removeFile(chatId, signed['id'] as String);
        }
      } catch (_) {}
      rethrow;
    }
  }

  Future<String> transcribe(String chatId, String fileId) async =>
      (await api.post<Map<String, dynamic>>(
            '/chats/$chatId/files/$fileId/transcribe',
            showProcessing: false,
          )).data!['text']
          as String;
  Future<void> removeFile(String chatId, String fileId) async {
    await api.delete<dynamic>('/chats/$chatId/files/$fileId');
  }

  Future<String> fileUrl(String chatId, String fileId) async =>
      (await api.get<Map<String, dynamic>>(
            '/chats/$chatId/files/$fileId/download-url',
          )).data!['signedUrl']
          as String;

  bool hasPendingTurn(String messageId) =>
      _turns.containsKey(messageId) && !_failed.contains(messageId);

  Future<ChatMessage> respond(String chatId, String messageId) async {
    final pending = _turns[messageId];
    if (pending == null) {
      return ChatMessage.fromJson(
        (await api.post<Map<String, dynamic>>(
          Endpoints.chatRespond(chatId),
          data: {'messageId': messageId},
          showProcessing: false,
        )).data!,
      );
    }
    if (_failed.contains(messageId)) {
      await api.post<Map<String, dynamic>>(
        '/chats/$chatId/turns',
        data: pending['payload'],
        showProcessing: false,
      );
      _failed.remove(messageId);
    }
    for (var attempt = 0; attempt < 80; attempt++) {
      final status = (await api.get<Map<String, dynamic>>(
        '/chats/$chatId/turns/${pending['id']}',
      )).data!;
      if (status['status'] == 'COMPLETED') {
        _turns.remove(messageId);
        _requests.remove('$chatId:${pending['text']}');
        return ChatMessage.fromJson(status['reply'] as Map<String, dynamic>);
      }
      if (status['status'] == 'FAILED') {
        _failed.add(messageId);
        throw ApiFailure(
          kind: FailureKind.server,
          code: status['failureCode'] as String?,
          message:
              'The assistant could not complete this reply. No credit was charged. Please retry.',
        );
      }
      await Future<void>.delayed(const Duration(seconds: 1));
    }
    throw const ApiFailure(
      kind: FailureKind.timeout,
      message: 'Your reply is still being prepared. Retry to check its status.',
    );
  }

  Future<Map<String, dynamic>> serviceProof(
    String quoteId,
    String passcode,
  ) async => (await api.post<Map<String, dynamic>>(
    '/finance/services/proof',
    data: {'quoteId': quoteId, 'passcode': passcode},
  )).data!;
  Future<Map<String, dynamic>> purchaseService(
    String quoteId,
    String proof,
    String requestKey,
  ) async => (await api.post<Map<String, dynamic>>(
    '/finance/services/orders',
    data: {'quoteId': quoteId, 'proof': proof, 'requestKey': requestKey},
  )).data!;
  Future<Map<String, dynamic>> serviceOrder(String id) async =>
      (await api.get<Map<String, dynamic>>(
        '/finance/services/orders/$id',
      )).data!;
  Future<List<Map<String, dynamic>>> serviceOrders() async =>
      ((await api.get<List<dynamic>>('/finance/services/orders')).data ?? [])
          .map((row) => Map<String, dynamic>.from(row as Map))
          .toList();
  Future<Map<String, dynamic>> renewalQuote(String orderId) async =>
      (await api.post<Map<String, dynamic>>(
        '/finance/services/orders/$orderId/renewal-quote',
        showProcessing: false,
      )).data!;
  Future<Map<String, dynamic>?> recoverServiceOrder(String quoteId) async {
    try {
      return (await api.get<Map<String, dynamic>>(
        '/finance/services/quotes/$quoteId/order',
      )).data!;
    } on ApiFailure catch (error) {
      if (error.statusCode == 404) return null;
      rethrow;
    }
  }

  Future<void> remindService(String id, DateTime date) async {
    await api.post<dynamic>(
      '/finance/services/orders/$id/reminders',
      data: {'dueAt': date.toUtc().toIso8601String()},
    );
  }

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
