class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.conversationId,
    required this.senderId,
    this.body,
    this.attachmentUrl,
    this.attachmentType,
    required this.createdAt,
  });

  final String id;
  final String conversationId;
  final String senderId;
  final String? body;
  final String? attachmentUrl;
  final String? attachmentType;
  final DateTime createdAt;

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      id: json['id'] as String,
      conversationId: json['conversation_id'] as String,
      senderId: json['sender_id'] as String,
      body: json['body'] as String?,
      attachmentUrl: json['attachment_url'] as String?,
      attachmentType: json['attachment_type'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }
}

class Conversation {
  const Conversation({
    required this.id,
    required this.lastMessageAt,
    required this.otherParticipantId,
    this.lastMessagePreview,
    this.unreadCount = 0,
  });

  final String id;
  final DateTime lastMessageAt;
  final String otherParticipantId;
  final String? lastMessagePreview;
  final int unreadCount;
}
