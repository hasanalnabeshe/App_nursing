import 'profile.dart';

class Answer {
  const Answer({
    required this.id,
    required this.questionId,
    required this.author,
    required this.body,
    required this.votesCount,
    required this.isBest,
    required this.createdAt,
    this.myVote,
  });

  final String id;
  final String questionId;
  final Profile author;
  final String body;
  final int votesCount;
  final bool isBest;
  final DateTime createdAt;
  final int? myVote;

  factory Answer.fromJson(Map<String, dynamic> json) {
    return Answer(
      id: json['id'] as String,
      questionId: json['question_id'] as String,
      author: Profile.fromJson(json['author'] as Map<String, dynamic>),
      body: json['body'] as String,
      votesCount: json['votes_count'] as int? ?? 0,
      isBest: json['is_best'] as bool? ?? false,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Answer withMyVote(int? value) {
    return Answer(
      id: id,
      questionId: questionId,
      author: author,
      body: body,
      votesCount: votesCount,
      isBest: isBest,
      createdAt: createdAt,
      myVote: value,
    );
  }
}
