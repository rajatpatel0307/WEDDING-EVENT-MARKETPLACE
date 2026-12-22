import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/di/providers.dart';
import '../../../core/network/socket_client.dart';
import '../../auth/auth_ui.dart';
import '../../customer_workspace/customer_workspace_ui.dart';
import '../../../app/di/phase5_providers.dart';
export '../../../app/di/phase5_providers.dart' show chatRepositoryProvider;
import '../domain/chat_models.dart';

class VisibleConversation extends Notifier<String?> {
  @override
  String? build() {
    ref.watch(communicationIdentityProvider);
    return null;
  }

  void show(String id) {
    if (ref.read(communicationIdentityProvider) != null) state = id;
  }

  void hide(String id) {
    if (state == id) state = null;
  }
}

final visibleConversationProvider =
    NotifierProvider<VisibleConversation, String?>(VisibleConversation.new);

final socketClientProvider = Provider<SocketClient?>((ref) {
  if (ref.watch(communicationIdentityProvider) == null) return null;
  final config = ref.watch(appConfigProvider),
      sessions = ref.watch(nativeSessionCookiesProvider);
  final client = SocketClient(
    url: config.baseUrl,
    origin: config.webOrigin,
    refresh: () => ref.read(authSessionProvider.notifier).refreshSession(),
    accessCookies: () async {
      await sessions.ready();
      final cookies = await sessions.jar.loadForRequest(
        Uri.parse('${config.baseUrl}/socket.io/'),
      );
      return cookies
          .where((c) => c.name == 'mn_access' || c.name == '__Secure-mn_access')
          .map((c) => '${c.name}=${c.value}')
          .join('; ');
    },
  );
  ref.onDispose(client.dispose);
  scheduleMicrotask(() => client.connect());
  return client;
});
final socketSignalsProvider = StreamProvider<SocketSignal>(
  (ref) => ref.watch(socketClientProvider)?.events ?? const Stream.empty(),
);
final socketConnectedProvider = Provider((ref) {
  ref.watch(socketSignalsProvider);
  return ref.watch(socketClientProvider)?.connected == true;
});
final conversationsProvider = FutureProvider.autoDispose
    .family<ConversationPage, ({int page, String search})>((ref, q) {
      if (ref.watch(communicationIdentityProvider) == null) {
        throw const CustomerAccessRequired();
      }
      ref.listen(socketSignalsProvider, (_, next) {
        if ([
          'connected',
          'receive_message',
          'conversation_created',
          'conversation_updated',
          'message_read',
        ].contains(next.asData?.value.event)) {
          ref.invalidateSelf();
        }
      });
      return ref.watch(chatRepositoryProvider).conversations(q.page, q.search);
    });
final conversationProvider = FutureProvider.autoDispose
    .family<Conversation, String>((ref, id) {
      if (ref.watch(communicationIdentityProvider) == null) {
        throw const CustomerAccessRequired();
      }
      return ref.watch(chatRepositoryProvider).conversation(id);
    });
