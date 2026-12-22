import '../domain/chat_repository.dart';
export '../domain/chat_repository.dart';

import 'dart:convert';
import 'dart:typed_data';

import '../../../core/network/customer_api_client.dart';
import '../../../core/utils/request_cancellation.dart';
import '../../payments/payments.dart';
import '../domain/chat_models.dart';

class ApiChatRepository implements ChatRepository {
  ApiChatRepository(this.client);
  final CustomerApiClient client;
  Future<Object?> _request(
    String path, {
    String method = 'GET',
    Map<String, Object?>? body,
    Map<String, Object?>? query,
    RequestCancellation? cancel,
  }) => client.request(
    path,
    method: method,
    body: body,
    query: query,
    cancellation: cancel,
    communication: true,
  );
  @override
  Future<ConversationPage> conversations(int page, String search) async =>
      ConversationPage.fromJson(
        jsonObject(
          await _request('/conversations', query: {'page': page, 'q': search}),
        ),
      );
  @override
  Future<Conversation> conversation(String id) async => Conversation.fromJson(
    jsonObject(await _request('/conversations/${recordId(id)}')),
  );
  @override
  Future<String> start(Map<String, Object?> context) async => recordId(
    jsonObject(
      await _request('/conversations', method: 'POST', body: context),
    )['id'],
  );
  @override
  Future<MessagePage> history(
    String id, {
    Map<String, dynamic>? cursor,
    RequestCancellation? cancel,
  }) async => MessagePage.fromJson(
    jsonObject(
      await _request(
        '/conversations/${recordId(id)}/messages',
        query: cursor,
        cancel: cancel,
      ),
    ),
  );
  @override
  Future<String> send(
    String id,
    String text,
    String clientId,
    String? attachment,
  ) async => recordId(
    jsonObject(
      await _request(
        '/conversations/${recordId(id)}/messages',
        method: 'POST',
        body: {
          'text': text.trim(),
          'clientMessageId': clientId,
          'attachmentToken': ?attachment,
        },
      ),
    )['id'],
  );
  @override
  Future<void> receipt(String id, {required bool read}) async {
    await _request(
      '/conversations/${recordId(id)}/${read ? 'read' : 'delivered'}',
      method: 'PATCH',
      body: {},
    );
  }

  @override
  Future<String> upload(
    String id,
    String name,
    Uint8List bytes,
    RequestCancellation cancel, {
    void Function(double)? progress,
  }) async {
    if (bytes.isEmpty ||
        bytes.length > 5 * 1024 * 1024 ||
        !RegExp(r'\.(pdf|png|jpe?g)$', caseSensitive: false).hasMatch(name)) {
      throw const FormatException('Choose a PDF, PNG or JPEG under 5 MB.');
    }
    return jsonObject(
          await client.request(
            '/conversations/${recordId(id)}/attachments',
            method: 'POST',
            body: {'name': name, 'base64': base64Encode(bytes)},
            cancellation: cancel,
            communication: true,
            onSendProgress: (sent, total) {
              if (total > 0) progress?.call(sent / total);
            },
          ),
        )['token']
        as String;
  }
}
