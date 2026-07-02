import 'profile.dart';

enum AppNotificationType {
  newAnswer,
  newMessage,
  postLiked,
  commentReply,
  bestAnswerSelected,
  newFollower,
  broadcast,
}

AppNotificationType _typeFromString(String value) => switch (value) {
  'new_answer' => AppNotificationType.newAnswer,
  'new_message' => AppNotificationType.newMessage,
  'post_liked' => AppNotificationType.postLiked,
  'comment_reply' => AppNotificationType.commentReply,
  'best_answer_selected' => AppNotificationType.bestAnswerSelected,
  'new_follower' => AppNotificationType.newFollower,
  _ => AppNotificationType.broadcast,
};

class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    this.actor,
    this.targetType,
    this.targetId,
    this.title,
    this.body,
    required this.isRead,
    required this.createdAt,
  });

  final String id;
  final AppNotificationType type;
  final Profile? actor;
  final String? targetType;
  final String? targetId;
  final String? title;
  final String? body;
  final bool isRead;
  final DateTime createdAt;

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    return AppNotification(
      id: json['id'] as String,
      type: _typeFromString(json['type'] as String),
      actor: json['actor'] != null
          ? Profile.fromJson(json['actor'] as Map<String, dynamic>)
          : null,
      targetType: json['target_type'] as String?,
      targetId: json['target_id'] as String?,
      title: json['title'] as String?,
      body: json['body'] as String?,
      isRead: json['is_read'] as bool? ?? false,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }
}
