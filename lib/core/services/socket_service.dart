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
  Future<void> connect(String url, {Map<String, String>? headers});

  Stream<SocketMessage> get messages;

  Future<void> send(Map<String, dynamic> payload);

  Future<void> disconnect();

  bool get isConnected;
}

/// [SocketService] backed by `web_socket_channel`.
@LazySingleton(as: SocketService)
class WebSocketService implements SocketService {
  WebSocketService()
    : _connect = ((uri) => WebSocketChannel.connect(uri, protocols: ['chat']));

  WebSocketService.forTesting(WebSocketChannel Function(Uri) connect)
    : _connect = connect;

  final WebSocketChannel Function(Uri) _connect;
  WebSocketChannel? _channel;
  StreamController<SocketMessage>? _controller;
  StreamSubscription<dynamic>? _subscription;
  bool _ready = false;
  int _generation = 0;

  @override
  bool get isConnected => _ready && _channel != null;

  @override
  Future<void> connect(String url, {Map<String, String>? headers}) async {
    final generation = ++_generation;
    await _closeCurrent();
    if (generation != _generation) return;

    final channel = _connect(Uri.parse(url));
    final controller = StreamController<SocketMessage>.broadcast();
    _controller = controller;
    _channel = channel;

    _subscription = channel.stream.listen(
      (event) {
        if (identical(_channel, channel) && event is String) {
          controller.add(SocketMessage.fromJson(event));
        }
      },
      onError: (_) => _finish(channel, controller),
      onDone: () => _finish(channel, controller),
      cancelOnError: true,
    );
    try {
      await channel.ready;
      if (generation == _generation && identical(_channel, channel)) {
        _ready = true;
      }
    } catch (_) {
      _finish(channel, controller);
      rethrow;
    }
  }

  void _finish(
    WebSocketChannel channel,
    StreamController<SocketMessage> controller,
  ) {
    if (!identical(_channel, channel)) return;
    _channel = null;
    _controller = null;
    unawaited(_subscription?.cancel());
    _subscription = null;
    _ready = false;
    unawaited(controller.close());
    unawaited(channel.sink.close().then<void>((_) {}, onError: (_) {}));
  }

  @override
  Stream<SocketMessage> get messages =>
      _controller?.stream ?? const Stream<SocketMessage>.empty();

  @override
  Future<void> send(Map<String, dynamic> payload) async {
    final channel = _channel;
    if (channel == null || !_ready) {
      throw StateError('Socket not connected');
    }
    channel.sink.add(jsonEncode(payload));
  }

  @override
  Future<void> disconnect() async {
    ++_generation;
    await _closeCurrent();
  }

  Future<void> _closeCurrent() async {
    final channel = _channel;
    final controller = _controller;
    final subscription = _subscription;
    _channel = null;
    _controller = null;
    _subscription = null;
    _ready = false;
    try {
      await subscription?.cancel();
      await channel?.sink.close();
    } finally {
      await controller?.close();
    }
  }
}
