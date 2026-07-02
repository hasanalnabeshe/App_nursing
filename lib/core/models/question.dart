import 'attachment.dart';
import 'category.dart';
import 'profile.dart';
import 'tag.dart';

class Question {
  const Question({
    required this.id,
    required this.author,
    required this.category,
    required this.title,
    required this.body,
    required this.language,
    required this.viewsCount,
    required this.answersCount,
    required this.votesCount,
    this.bestAnswerId,
    required this.isLocked,
    required this.createdAt,
    this.tags = const [],
    this.attachments = const [],
    this.myVote,
    this.isSaved = false,
  });

  final String id;
  final Profile author;
  final Category? category;
  final String title;
  final String body;
  final String language;
  final int viewsCount;
  final int answersCount;
  final int votesCount;
  final String? bestAnswerId;
  final bool isLocked;
  final DateTime createdAt;
  final List<Tag> tags;
  final List<Attachment> attachments;
  final int? myVote;
  final bool isSaved;

  factory Question.fromJson(Map<String, dynamic> json) {
    final tagLinks = (json['question_tags'] as List?) ?? const [];
    final attachmentsJson = (json['question_attachments'] as List?) ?? const [];
    final savedJson = (json['saved_posts'] as List?) ?? const [];

    return Question(
      id: json['id'] as String,
      author: Profile.fromJson(json['author'] as Map<String, dynamic>),
      category: json['category'] != null
          ? Category.fromJson(json['category'] as Map<String, dynamic>)
          : null,
      title: json['title'] as String,
      body: json['body'] as String,
      language: json['language'] as String? ?? 'de',
      viewsCount: json['views_count'] as int? ?? 0,
      answersCount: json['answers_count'] as int? ?? 0,
      votesCount: json['votes_count'] as int? ?? 0,
      bestAnswerId: json['best_answer_id'] as String?,
      isLocked: json['is_locked'] as bool? ?? false,
      createdAt: DateTime.parse(json['created_at'] as String),
      tags: tagLinks
          .map((e) => Tag.fromJson(e['tag'] as Map<String, dynamic>))
          .toList(),
      attachments: attachmentsJson
          .map((e) => Attachment.fromJson(e as Map<String, dynamic>))
          .toList(),
      isSaved: savedJson.isNotEmpty,
    );
  }

  Question withSaved(bool saved) {
    return Question(
      id: id,
      author: author,
      category: category,
      title: title,
      body: body,
      language: language,
      viewsCount: viewsCount,
      answersCount: answersCount,
      votesCount: votesCount,
      bestAnswerId: bestAnswerId,
      isLocked: isLocked,
      createdAt: createdAt,
      tags: tags,
      attachments: attachments,
      myVote: myVote,
      isSaved: saved,
    );
  }

  Question withMyVote(int? value) {
    return Question(
      id: id,
      author: author,
      category: category,
      title: title,
      body: body,
      language: language,
      viewsCount: viewsCount,
      answersCount: answersCount,
      votesCount: votesCount,
      bestAnswerId: bestAnswerId,
      isLocked: isLocked,
      createdAt: createdAt,
      tags: tags,
      attachments: attachments,
      myVote: value,
      isSaved: isSaved,
    );
  }
}
