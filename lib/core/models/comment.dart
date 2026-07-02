import 'profile.dart';

class Comment {
  const Comment({
    required this.id,
    required this.author,
    required this.targetType,
    required this.targetId,
    required this.body,
    required this.createdAt,
  });

  final String id;
  final Profile author;
  final String targetType;
  final String targetId;
  final String body;
  final DateTime createdAt;

  factory Comment.fromJson(Map<String, dynamic> json) {
    return Comment(
      id: json['id'] as String,
      author: Profile.fromJson(json['author'] as Map<String, dynamic>),
      targetType: json['target_type'] as String,
      targetId: json['target_id'] as String,
      body: json['body'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }
}
