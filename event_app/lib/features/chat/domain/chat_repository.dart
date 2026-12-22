import 'dart:typed_data';

import '../../../core/utils/request_cancellation.dart';
import 'chat_models.dart';

abstract class ChatRepository {
  Future<ConversationPage> conversations(int page, String search);
  Future<Conversation> conversation(String id);
  Future<String> start(Map<String, Object?> context);
  Future<MessagePage> history(
    String id, {
    Map<String, dynamic>? cursor,
    RequestCancellation? cancel,
  });
  Future<String> send(
    String id,
    String text,
    String clientId,
    String? attachment,
  );
  Future<void> receipt(String id, {required bool read});
  Future<String> upload(
    String id,
    String name,
    Uint8List bytes,
    RequestCancellation cancel, {
    void Function(double)? progress,
  });
}
