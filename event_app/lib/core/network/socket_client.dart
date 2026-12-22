import 'dart:async';
import 'dart:math';

import 'package:socket_io_client/socket_io_client.dart' as io;

class SocketSignal {
  const SocketSignal(this.event, this.payload);
  final String event;
  final Map<String, dynamic> payload;
  static SocketSignal? parse(String event, dynamic value) {
    if (value is! Map || value.keys.any((dynamic key) => key is! String)) {
      return null;
    }
    final j = Map<String, dynamic>.from(value);
    for (final key in ['conversationId', 'userId', 'id']) {
      if (j[key] != null) {
        if (j[key] is! String ||
            !RegExp(r'^[a-fA-F0-9]{8}-(?:[a-fA-F0-9]{4}-){3}[a-fA-F0-9]{12}$')
                .hasMatch(j[key] as String)) {
          return null;
        }
        j[key] = (j[key] as String).toLowerCase();
      }
    }
    return SocketSignal(event, j);
  }
}

/// One socket per authenticated identity. Native uses the existing access cookie
/// over websocket headers; no tokens in URLs and no parallel refresh system.
class SocketClient {
  SocketClient({
    required this.url,
    required this.origin,
    required this.accessCookies,
    required this.refresh,
  });
  final String url, origin;
  final Future<String> Function() accessCookies;
  final Future<bool> Function() refresh;
  final _events = StreamController<SocketSignal>.broadcast();
  Stream<SocketSignal> get events => _events.stream;
  io.Socket? _socket;
  Timer? _retry;
  bool _closed = false, _suspended = false, _connecting = false;
  int _attempt = 0, _epoch = 0;
  final Set<String> _rooms = {};
  bool get connected => _socket?.connected == true;
  void _publish(String event, Map<String, dynamic> data) {
    if (!_closed) _events.add(SocketSignal(event, data));
  }

  Future<void> connect({bool renew = false}) async {
    if (_closed || _suspended || _connecting || connected) return;
    _connecting = true;
    final epoch = ++_epoch;
    try {
      if (renew && !await refresh()) throw StateError('Session unavailable.');
      final cookie = await accessCookies();
      if (_closed || _suspended || epoch != _epoch) return;
      if (cookie.isEmpty) throw StateError('Access session missing.');
      _socket?.dispose();
      final socket = _socket = io.io(
        url,
        io.OptionBuilder()
            .setTransports(['websocket'])
            .disableAutoConnect()
            .disableReconnection()
            .enableForceNew()
            .setExtraHeaders({'Cookie': cookie, 'Origin': origin})
            .build(),
      );
      socket.onConnect((_) {
        if (_closed || epoch != _epoch) return;
        _attempt = 0;
        _publish('connected', {});
        for (final room in _rooms) {
          subscribe(room);
        }
      });
      socket.onDisconnect((_) {
        if (_closed || epoch != _epoch) return;
        _publish('disconnected', {});
        _schedule();
      });
      socket.onConnectError((_) {
        if (epoch == _epoch) {
          _publish('disconnected', {});
          _schedule();
        }
      });
      for (final name in [
        'receive_message',
        'message_sent',
        'message_deleted',
        'conversation_created',
        'conversation_updated',
        'message_delivered',
        'message_read',
        'typing_start',
        'typing_stop',
        'user_online',
        'user_offline',
        'new_notification',
        'notification_count_updated',
        'notification_read',
        'order_updated',
      ]) {
        socket.on(name, (value) {
          if (_closed || epoch != _epoch) return;
          final signal = SocketSignal.parse(name, value);
          if (signal != null) _events.add(signal);
        });
      }
      socket.connect();
    } catch (_) {
      if (!_closed && epoch == _epoch) {
        _publish('disconnected', {});
        _schedule();
      }
    } finally {
      _connecting = false;
    }
  }

  void _schedule() {
    if (_closed || _suspended || _retry?.isActive == true || _attempt >= 8) {
      return;
    }
    final seconds = min(60, pow(2, _attempt++).toInt());
    _retry = Timer(
      Duration(milliseconds: seconds * 1000 + Random().nextInt(800)),
      () => connect(renew: true),
    );
  }

  Future<Map<String, dynamic>> emitAck(
    String event,
    Map<String, Object?> payload,
  ) async {
    final socket = _socket;
    if (socket == null || !socket.connected) {
      throw StateError('Connection unavailable.');
    }
    final pending = Completer<Map<String, dynamic>>();
    socket.emitWithAck(
      event,
      payload,
      ack: (dynamic value) {
        if (!pending.isCompleted) {
          if (value is Map && value['ok'] == true) {
            pending.complete(
              value['data'] is Map
                  ? Map<String, dynamic>.from(value['data'] as Map)
                  : {},
            );
          } else {
            pending.completeError(StateError('Event not acknowledged.'));
          }
        }
      },
    );
    return pending.future.timeout(const Duration(seconds: 10));
  }

  Future<void> subscribe(String id) async {
    _rooms.add(id);
    if (!connected) return;
    try {
      final reply = await emitAck('join_conversation', {'conversationId': id});
      _publish('presence', {
        'conversationId': id,
        'online': reply['online'] == true,
      });
    } catch (_) {
      _publish('subscription_failed', {'conversationId': id});
    }
  }

  void leave(String id) {
    _rooms.remove(id);
    if (connected) {
      _socket?.emit('leave_conversation', {'conversationId': id});
    }
  }

  void typing(String id, bool typing) {
    if (connected && _rooms.contains(id)) {
      _socket?.emit(typing ? 'typing_start' : 'typing_stop', {
        'conversationId': id,
      });
    }
  }

  void suspend() {
    _suspended = true;
    _retry?.cancel();
    _epoch++;
    _socket?.dispose();
    _socket = null;
    _publish('disconnected', {});
  }

  void resume() {
    if (_closed) return;
    _suspended = false;
    _attempt = 0;
    connect(renew: true);
  }

  void dispose() {
    _closed = true;
    _epoch++;
    _retry?.cancel();
    _socket?.dispose();
    _rooms.clear();
    _events.close();
  }
}

class TypingThrottle {
  TypingThrottle(this.send);
  final void Function(bool) send;
  Timer? _stop;
  DateTime? _last;
  void changed(String text, {DateTime? now}) {
    final at = now ?? DateTime.now();
    if (text.trim().isEmpty) {
      stop();
      return;
    }
    if (_last == null || at.difference(_last!) >= const Duration(seconds: 3)) {
      send(true);
      _last = at;
    }
    _stop?.cancel();
    _stop = Timer(const Duration(seconds: 3), stop);
  }

  void stop() {
    _stop?.cancel();
    if (_last != null) send(false);
    _last = null;
  }

  void dispose() => stop();
}
