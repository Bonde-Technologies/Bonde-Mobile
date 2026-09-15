import 'dart:async';
import 'dart:convert';

import 'package:injectable/injectable.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

/// A single message received over the socket.
class SocketMessage {
  const SocketMessage({required this.type, this.data});

  /// Message discriminator, e.g. `message.new`, `transaction.created`.
  final String type;

  /// Structured payload (already JSON-decoded).
  final Object? data;

  factory SocketMessage.fromJson(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is Map<String, dynamic>) {
      return SocketMessage(
        type: decoded['type'] as String? ?? 'unknown',
        data: decoded['data'],
      );
    }
    return SocketMessage(type: 'unknown', data: decoded);
  }
}

/// Socket transport abstraction.
///
/// Chat is currently REST-first; this provides a pluggable realtime layer
/// so features can opt into live updates without tying the UI to a specific
/// implementation (websocket today, SSE or native push later).
abstract interface class SocketService {
  Future<void> connect(
    String url, {
    Map<String, String>? headers,
  });

  Stream<SocketMessage> get messages;

  Future<void> send(Map<String, dynamic> payload);

  Future<void> disconnect();

  bool get isConnected;
}

/// [SocketService] backed by `web_socket_channel`.
@LazySingleton(as: SocketService)
class WebSocketService implements SocketService {
  WebSocketChannel? _channel;
  StreamController<SocketMessage>? _controller;

  @override
  bool get isConnected => _channel != null;

  @override
  Future<void> connect(String url, {Map<String, String>? headers}) async {
    await disconnect();

    final channel = WebSocketChannel.connect(
      Uri.parse(url),
      protocols: <String>['chat'],
    );

    _controller = StreamController<SocketMessage>.broadcast();
    _channel = channel;

    channel.stream.listen(
      (event) {
        if (event is String) {
          _controller?.add(SocketMessage.fromJson(event));
        }
      },
      onError: (_) => _controller?.close(),
      onDone: () => _controller?.close(),
    );
  }

  @override
  Stream<SocketMessage> get messages =>
      _controller?.stream ?? const Stream<SocketMessage>.empty();

  @override
  Future<void> send(Map<String, dynamic> payload) async {
    final channel = _channel;
    if (channel == null) {
      throw StateError('Socket not connected');
    }
    channel.sink.add(jsonEncode(payload));
  }

  @override
  Future<void> disconnect() async {
    await _channel?.sink.close();
    await _controller?.close();
    _channel = null;
    _controller = null;
  }
}