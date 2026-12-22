import '../../auth/auth_ui.dart';

import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/transaction_id.dart';
import '../../../core/utils/request_cancellation.dart';
import '../../../shared/widgets/workspace_widgets.dart' show workspaceError;
import '../domain/chat_models.dart';
import 'chat_providers.dart';

class PendingMessage {
  PendingMessage(this.text, this.key, this.attachment);
  final String text, key;
  final String? attachment;
}

class ChatState {
  const ChatState({
    this.messages = const [],
    this.loading = false,
    this.sending = false,
    this.hasMore = false,
    this.typing = false,
    this.online,
    this.cursor,
    this.error = '',
    this.pending,
    this.attachment,
    this.attachmentName = '',
    this.uploadProgress,
  });
  final List<ChatMessage> messages;
  final bool loading, sending, hasMore, typing;
  final bool? online;
  final Map<String, dynamic>? cursor;
  final String error, attachmentName;
  final PendingMessage? pending;
  final String? attachment;
  final double? uploadProgress;
  ChatState copy({
    List<ChatMessage>? messages,
    bool? loading,
    bool? sending,
    bool? hasMore,
    bool? typing,
    bool? online,
    bool clearPresence = false,
    Map<String, dynamic>? cursor,
    String? error,
    PendingMessage? pending,
    bool clearPending = false,
    String? attachment,
    String? attachmentName,
    bool clearAttachment = false,
    double? uploadProgress,
  }) => ChatState(
    messages: messages ?? this.messages,
    loading: loading ?? this.loading,
    sending: sending ?? this.sending,
    hasMore: hasMore ?? this.hasMore,
    typing: typing ?? this.typing,
    online: clearPresence ? null : online ?? this.online,
    cursor: cursor ?? this.cursor,
    error: error ?? this.error,
    pending: clearPending ? null : pending ?? this.pending,
    attachment: clearAttachment ? null : attachment ?? this.attachment,
    uploadProgress: clearAttachment
        ? null
        : uploadProgress ?? this.uploadProgress,
    attachmentName: clearAttachment
        ? ''
        : attachmentName ?? this.attachmentName,
  );
}

class ChatController extends Notifier<ChatState> {
  ChatController(this.id);
  final String id;
  int epoch = 0;
  bool _reading = false, _dirty = false, visible = false;
  Timer? _typingExpiry;
  RequestCancellation? _upload;
  RequestCancellation? _historyCancel;
  @override
  ChatState build() {
    ref.watch(communicationIdentityProvider);
    epoch++;
    _reading = false;
    _dirty = false;
    visible = false;
    ref.onDispose(() {
      epoch++;
      _typingExpiry?.cancel();
      _upload?.cancel();
      _historyCancel?.cancel();
    });
    ref.listen(socketSignalsProvider, (_, value) {
      final signal = value.asData?.value;
      if (signal == null) return;
      if (signal.event == 'disconnected') {
        state = state.copy(typing: false, clearPresence: true);
        return;
      }
      if (signal.event == 'connected') {
        refresh();
        return;
      }
      final peer = ref.read(conversationProvider(id)).asData?.value.peerId;
      if (signal.payload['userId'] == peer &&
          ['user_online', 'user_offline'].contains(signal.event)) {
        state = state.copy(online: signal.event == 'user_online');
      }
      if (signal.payload['conversationId'] != id) return;
      if (signal.event == 'presence') {
        state = state.copy(online: signal.payload['online'] == true);
      }
      if (signal.event.startsWith('typing_') &&
          signal.payload['userId'] == peer) {
        _typingExpiry?.cancel();
        state = state.copy(typing: signal.event == 'typing_start');
        _typingExpiry = Timer(const Duration(seconds: 6), () {
          if (ref.mounted) state = state.copy(typing: false);
        });
      }
      if ([
        'receive_message',
        'message_sent',
        'message_deleted',
        'message_read',
        'message_delivered',
      ].contains(signal.event)) {
        refresh();
      }
    });
    return const ChatState(loading: true);
  }

  bool current(int e, String? owner) =>
      ref.mounted &&
      e == epoch &&
      owner != null &&
      ref.read(communicationIdentityProvider) == owner;
  Future<void> refresh({bool older = false}) async {
    if (_reading) {
      if (!older) _dirty = true;
      return;
    }
    final owner = ref.read(communicationIdentityProvider);
    if (owner == null) return;
    final e = epoch,
        repository = ref.read(chatRepositoryProvider),
        c = RequestCancellation();
    _historyCancel = c;
    _reading = true;
    state = state.copy(loading: true, error: '');
    try {
      var page = await repository.history(
        id,
        cursor: older ? state.cursor : null,
        cancel: c,
      );
      if (!current(e, owner)) return;
      final existingIds = state.messages.map((m) => m.id).toSet();
      var incoming = page.messages;
      var gap =
          !older &&
          existingIds.isNotEmpty &&
          !incoming.any((m) => existingIds.contains(m.id));
      // Recover a bounded backlog after reconnect; any larger gap remains
      // reachable through the same authorized older-history cursor.
      for (var pages = 0; gap && page.hasMore && pages < 3; pages++) {
        page = await repository.history(id, cursor: page.cursor, cancel: c);
        if (!current(e, owner)) return;
        incoming = mergeMessages(incoming, page.messages);
        gap = !incoming.any((m) => existingIds.contains(m.id));
      }
      final merged = mergeMessages(state.messages, incoming);
      final found =
          state.pending != null &&
          merged.any((m) => m.clientId == state.pending!.key);
      state = state.copy(
        messages: merged,
        loading: false,
        hasMore: older || state.messages.isEmpty || gap
            ? page.hasMore
            : state.hasMore,
        cursor: older || state.messages.isEmpty || gap
            ? page.cursor
            : state.cursor,
        clearPending: found,
        clearAttachment: found,
      );
      await repository.receipt(id, read: visible);
    } catch (error) {
      if (current(e, owner)) {
        state = state.copy(loading: false, error: workspaceError(error));
      }
    } finally {
      if (current(e, owner)) {
        _reading = false;
        if (_dirty) {
          _dirty = false;
          unawaited(refresh());
        }
      }
    }
  }

  Future<bool> send(String text, {bool retry = false}) async {
    if (state.sending || (state.pending != null && !retry)) return false;
    final owner = ref.read(communicationIdentityProvider);
    if (owner == null) return false;
    final trimmed = text.trim();
    if (!retry &&
        (trimmed.length > 5000 ||
            (trimmed.isEmpty && state.attachment == null))) {
      return false;
    }
    final e = epoch,
        repository = ref.read(chatRepositoryProvider),
        pending = retry
            ? state.pending!
            : PendingMessage(trimmed, transactionId(), state.attachment);
    state = state.copy(sending: true, pending: pending, error: '');
    try {
      // A lost acknowledgement is reconciled before explicit same-key replay.
      if (retry) {
        final history = await repository.history(id);
        if (!current(e, owner)) return false;
        state = state.copy(
          messages: mergeMessages(state.messages, history.messages),
        );
        if (state.messages.any((m) => m.clientId == pending.key)) {
          state = state.copy(
            sending: false,
            clearPending: true,
            clearAttachment: true,
          );
          return true;
        }
      }
      await repository.send(id, pending.text, pending.key, pending.attachment);
      if (!current(e, owner)) return false;
      state = state.copy(
        sending: false,
        clearPending: true,
        clearAttachment: true,
      );
      await refresh();
      return current(e, owner);
    } catch (error) {
      if (current(e, owner)) {
        state = state.copy(
          sending: false,
          pending: pending,
          error:
              'Message not confirmed. Check history or retry the same message. ${workspaceError(error)}',
        );
      }
      return false;
    }
  }

  Future<void> attach(String name, Uint8List bytes) async {
    if (state.sending || state.pending != null) return;
    final owner = ref.read(communicationIdentityProvider), e = epoch;
    _upload?.cancel();
    final cancel = _upload = RequestCancellation();
    state = state.copy(sending: true, error: '');
    try {
      final token = await ref
          .read(chatRepositoryProvider)
          .upload(
            id,
            name,
            bytes,
            cancel,
            progress: (progress) {
              if (current(e, owner)) {
                state = state.copy(uploadProgress: progress);
              }
            },
          );
      if (current(e, owner)) {
        state = state.copy(
          attachment: token,
          attachmentName: name,
          sending: false,
        );
      }
    } catch (_) {
      if (current(e, owner)) {
        state = state.copy(
          sending: false,
          error: 'Choose a PDF, PNG or JPEG under 5 MB, or retry the upload.',
        );
      }
    }
  }

  void cancelAttachment() {
    _upload?.cancel();
    state = state.copy(clearAttachment: true, sending: false);
  }

  void setVisible(bool value) {
    visible = value;
    final current = ref.read(visibleConversationProvider.notifier);
    if (value) {
      current.show(id);
    } else {
      current.hide(id);
    }
    if (value) {
      refresh();
    } else {
      state = state.copy(typing: false);
    }
  }
}

final chatControllerProvider = NotifierProvider.autoDispose
    .family<ChatController, ChatState, String>(ChatController.new);
