import '../../payments/payments.dart';

class Conversation {
  Conversation.fromJson(Map<String, dynamic> j)
    : id = recordId(j['id']),
      name = jsonText(j['customer']),
      image = jsonText(j['image']),
      peerId = recordId(j['peerId']),
      lastMessage = jsonText(j['lastMessage']),
      updatedAt = jsonText(j['updatedAt']),
      unread = int.tryParse('${j['unread']}') ?? 0,
      booking = jsonText(j['booking']);
  final String id, name, image, peerId, lastMessage, updatedAt, booking;
  final int unread;
}

class ConversationPage {
  ConversationPage.fromJson(Map<String, dynamic> j)
    : rows = jsonRows(j['rows']).map(Conversation.fromJson).toList(),
      hasMore = j['hasMore'] == true;
  final List<Conversation> rows;
  final bool hasMore;
}

class ChatMessage {
  ChatMessage.fromJson(Map<String, dynamic> j)
    : id = recordId(j['id']),
      sender = recordId(j['sender']),
      clientId = jsonText(j['clientMessageId']).toLowerCase(),
      text = jsonText(j['text']),
      status = jsonText(j['status']),
      createdAt = DateTime.parse(jsonText(j['createdAt'])),
      mine = j['mine'] == true,
      deleted = j['deletedAt'] != null,
      hasAttachment = jsonFlag(j['hasAttachment']),
      attachmentName = jsonText(j['attachmentName']),
      mime = jsonText(j['attachmentMime']);
  final String id, sender, clientId, text, status, attachmentName, mime;
  final DateTime createdAt;
  final bool mine, deleted, hasAttachment;
}

List<ChatMessage> mergeMessages(
  List<ChatMessage> old,
  List<ChatMessage> incoming,
) {
  final byId = {for (final m in old) m.id: m};
  for (final m in incoming) {
    final previous = byId[m.id];
    const receipts = {'Sent': 0, 'Delivered': 1, 'Read': 2};
    if (!m.deleted &&
        previous != null &&
        (previous.deleted ||
            (receipts[previous.status] ?? 0) > (receipts[m.status] ?? 0))) {
      continue;
    }
    byId[m.id] = m;
  }
  return byId.values.toList()..sort((a, b) {
    final byDate = a.createdAt.compareTo(b.createdAt);
    return byDate != 0 ? byDate : a.id.compareTo(b.id);
  });
}

class MessagePage {
  MessagePage.fromJson(Map<String, dynamic> j)
    : messages = jsonRows(j['messages']).map(ChatMessage.fromJson).toList(),
      hasMore = j['hasMore'] == true,
      cursor = j['nextCursor'] == null ? null : jsonObject(j['nextCursor']);
  final List<ChatMessage> messages;
  final bool hasMore;
  final Map<String, dynamic>? cursor;
}
