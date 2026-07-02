import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../../core/errors/exceptions.dart';
import '../../../core/models/answer.dart';
import '../../../core/models/attachment.dart';
import '../../../core/models/comment.dart';
import '../../../core/models/question.dart';
import '../../../core/models/tag.dart';

enum QuestionSort { latest, mostViewed, mostActive }

const String _questionSelect = '''
  *,
  author:profiles!questions_author_id_fkey(*),
  category:categories(*),
  question_tags(tag:tags(*)),
  question_attachments(*)
''';

class QuestionsRepository {
  QuestionsRepository(this._client);

  final SupabaseClient _client;

  // `votes` and `comments` use polymorphic target_type/target_id columns
  // (a row can point at either a question or an answer), so they have no
  // real foreign key PostgREST can embed. The viewer's vote is fetched in
  // a separate batched query and merged in below instead.
  //
  // `saved_posts`, on the other hand, has a real FK to `questions`, so it
  // can be embedded directly (filtered to the current viewer).
  String _questionSelectFor(String? userId) {
    if (userId == null) return _questionSelect;
    return '$_questionSelect, saved_posts(user_id)';
  }

  PostgrestFilterBuilder<List<Map<String, dynamic>>> _applySavedPostsFilter(
    PostgrestFilterBuilder<List<Map<String, dynamic>>> query,
    String? userId,
  ) {
    if (userId == null) return query;
    return query.eq('saved_posts.user_id', userId);
  }

  Future<List<Question>> _attachMyVotes(
    List<Question> questions,
    String? viewerId,
  ) async {
    if (viewerId == null || questions.isEmpty) return questions;
    final ids = questions.map((q) => q.id).toList();
    final rows = await _client
        .from('votes')
        .select('target_id, value')
        .eq('user_id', viewerId)
        .eq('target_type', 'question')
        .inFilter('target_id', ids);
    final voteByQuestionId = {
      for (final row in rows as List)
        row['target_id'] as String: row['value'] as int,
    };
    return questions
        .map((q) => q.withMyVote(voteByQuestionId[q.id]))
        .toList();
  }

  Future<List<Answer>> _attachAnswerVotes(
    List<Answer> answers,
    String? viewerId,
  ) async {
    if (viewerId == null || answers.isEmpty) return answers;
    final ids = answers.map((a) => a.id).toList();
    final rows = await _client
        .from('votes')
        .select('target_id, value')
        .eq('user_id', viewerId)
        .eq('target_type', 'answer')
        .inFilter('target_id', ids);
    final voteByAnswerId = {
      for (final row in rows as List)
        row['target_id'] as String: row['value'] as int,
    };
    return answers.map((a) => a.withMyVote(voteByAnswerId[a.id])).toList();
  }

  Future<List<Question>> getQuestions({
    String? categorySlug,
    String? tagName,
    String? searchQuery,
    String? language,
    QuestionSort sort = QuestionSort.latest,
    int page = 0,
    int pageSize = 20,
    String? viewerId,
  }) async {
    try {
      dynamic query = _client
          .from('questions')
          .select(_questionSelectFor(viewerId))
          .eq('is_deleted', false);

      if (categorySlug != null) {
        final category = await _client
            .from('categories')
            .select('id')
            .eq('slug', categorySlug)
            .maybeSingle();
        if (category == null) return [];
        query = query.eq('category_id', category['id']);
      }
      if (language != null) {
        query = query.eq('language', language);
      }
      if (searchQuery != null && searchQuery.trim().isNotEmpty) {
        final escaped = searchQuery.trim().replaceAll('%', '');
        query = query.or('title.ilike.%$escaped%,body.ilike.%$escaped%');
      }
      if (tagName != null) {
        final tag = await _client
            .from('tags')
            .select('id')
            .eq('name', tagName)
            .maybeSingle();
        if (tag == null) return [];
        final links = await _client
            .from('question_tags')
            .select('question_id')
            .eq('tag_id', tag['id']);
        final ids = (links as List)
            .map((e) => e['question_id'] as String)
            .toList();
        if (ids.isEmpty) return [];
        query = query.inFilter('id', ids);
      }

      query = _applySavedPostsFilter(query, viewerId);

      final orderColumn = switch (sort) {
        QuestionSort.latest => 'created_at',
        QuestionSort.mostViewed => 'views_count',
        QuestionSort.mostActive => 'votes_count',
      };

      final data = await query
          .order(orderColumn, ascending: false)
          .range(page * pageSize, page * pageSize + pageSize - 1);

      final questions = (data as List)
          .map((e) => Question.fromJson(e as Map<String, dynamic>))
          .toList();
      return _attachMyVotes(questions, viewerId);
    } catch (e) {
      throw mapExceptionToFailure(e);
    }
  }

  Future<List<Question>> getQuestionsByAuthor(
    String authorId, {
    String? viewerId,
  }) async {
    try {
      dynamic query = _client
          .from('questions')
          .select(_questionSelectFor(viewerId))
          .eq('author_id', authorId)
          .eq('is_deleted', false);
      query = _applySavedPostsFilter(query, viewerId);
      final data = await query.order('created_at', ascending: false);
      final questions = (data as List)
          .map((e) => Question.fromJson(e as Map<String, dynamic>))
          .toList();
      return _attachMyVotes(questions, viewerId);
    } catch (e) {
      throw mapExceptionToFailure(e);
    }
  }

  Future<List<Question>> getSavedQuestions(String userId) async {
    try {
      final data = await _client
          .from('saved_posts')
          .select('question:questions($_questionSelect)')
          .eq('user_id', userId)
          .order('created_at', ascending: false);
      final questions = (data as List)
          .map(
            (e) => Question.fromJson(
              e['question'] as Map<String, dynamic>,
            ).withSaved(true),
          )
          .toList();
      return _attachMyVotes(questions, userId);
    } catch (e) {
      throw mapExceptionToFailure(e);
    }
  }

  Future<Question> getQuestionById(String id, {String? viewerId}) async {
    try {
      dynamic query = _client
          .from('questions')
          .select(_questionSelectFor(viewerId))
          .eq('id', id);
      query = _applySavedPostsFilter(query, viewerId);
      final data = await query.single();
      final question = Question.fromJson(data);
      final withVote = await _attachMyVotes([question], viewerId);
      return withVote.first;
    } catch (e) {
      throw mapExceptionToFailure(e);
    }
  }

  Future<void> incrementViews(String questionId) async {
    try {
      await _client.rpc(
        'increment_question_views',
        params: {'p_question_id': questionId},
      );
    } catch (_) {
      // Non-critical; ignore failures (e.g. offline).
    }
  }

  Future<Question> createQuestion({
    required String authorId,
    required String title,
    required String body,
    String? categoryId,
    required String language,
    List<String> tagNames = const [],
    List<File> attachments = const [],
  }) async {
    try {
      final questionData = await _client
          .from('questions')
          .insert({
            'author_id': authorId,
            'title': title,
            'body': body,
            'category_id': categoryId,
            'language': language,
          })
          .select()
          .single();
      final questionId = questionData['id'] as String;

      for (final name in tagNames) {
        final tagId = await _getOrCreateTagId(name);
        await _client.from('question_tags').insert({
          'question_id': questionId,
          'tag_id': tagId,
        });
      }

      for (final file in attachments) {
        await _uploadAttachment(
          ownerId: authorId,
          questionId: questionId,
          file: file,
        );
      }

      return getQuestionById(questionId, viewerId: authorId);
    } catch (e) {
      throw mapExceptionToFailure(e);
    }
  }

  Future<void> updateQuestion({
    required String questionId,
    String? title,
    String? body,
    String? categoryId,
  }) async {
    try {
      await _client
          .from('questions')
          .update({
            if (title != null) 'title': title,
            if (body != null) 'body': body,
            if (categoryId != null) 'category_id': categoryId,
          })
          .eq('id', questionId);
    } catch (e) {
      throw mapExceptionToFailure(e);
    }
  }

  Future<void> deleteQuestion(String questionId) async {
    try {
      await _client
          .from('questions')
          .update({'is_deleted': true})
          .eq('id', questionId);
    } catch (e) {
      throw mapExceptionToFailure(e);
    }
  }

  Future<void> toggleSavePost({
    required String userId,
    required String questionId,
    required bool save,
  }) async {
    try {
      if (save) {
        await _client.from('saved_posts').insert({
          'user_id': userId,
          'question_id': questionId,
        });
      } else {
        await _client
            .from('saved_posts')
            .delete()
            .eq('user_id', userId)
            .eq('question_id', questionId);
      }
    } catch (e) {
      throw mapExceptionToFailure(e);
    }
  }

  // ---------------------------------------------------------------------
  // Answers
  // ---------------------------------------------------------------------

  static const String _answerSelect = '''
    *,
    author:profiles!answers_author_id_fkey(*)
  ''';

  Future<List<Answer>> getAnswers(String questionId, {String? viewerId}) async {
    try {
      final data = await _client
          .from('answers')
          .select(_answerSelect)
          .eq('question_id', questionId)
          .eq('is_deleted', false)
          .order('is_best', ascending: false)
          .order('votes_count', ascending: false);
      final answers = (data as List)
          .map((e) => Answer.fromJson(e as Map<String, dynamic>))
          .toList();
      return _attachAnswerVotes(answers, viewerId);
    } catch (e) {
      throw mapExceptionToFailure(e);
    }
  }

  Future<List<Answer>> getAnswersByAuthor(String authorId) async {
    try {
      final data = await _client
          .from('answers')
          .select(_answerSelect)
          .eq('author_id', authorId)
          .eq('is_deleted', false)
          .order('created_at', ascending: false);
      return (data as List)
          .map((e) => Answer.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw mapExceptionToFailure(e);
    }
  }

  Future<Answer> createAnswer({
    required String questionId,
    required String authorId,
    required String body,
  }) async {
    try {
      final data = await _client
          .from('answers')
          .insert({
            'question_id': questionId,
            'author_id': authorId,
            'body': body,
          })
          .select(_answerSelect)
          .single();
      return Answer.fromJson(data);
    } catch (e) {
      throw mapExceptionToFailure(e);
    }
  }

  Future<void> updateAnswer(String answerId, String body) async {
    try {
      await _client.from('answers').update({'body': body}).eq('id', answerId);
    } catch (e) {
      throw mapExceptionToFailure(e);
    }
  }

  Future<void> deleteAnswer(String answerId) async {
    try {
      await _client
          .from('answers')
          .update({'is_deleted': true})
          .eq('id', answerId);
    } catch (e) {
      throw mapExceptionToFailure(e);
    }
  }

  Future<String?> getQuestionIdForAnswer(String answerId) async {
    try {
      final data = await _client
          .from('answers')
          .select('question_id')
          .eq('id', answerId)
          .maybeSingle();
      return data?['question_id'] as String?;
    } catch (e) {
      throw mapExceptionToFailure(e);
    }
  }

  Future<void> selectBestAnswer({
    required String questionId,
    required String answerId,
  }) async {
    try {
      await _client.rpc(
        'select_best_answer',
        params: {'p_question_id': questionId, 'p_answer_id': answerId},
      );
    } catch (e) {
      throw mapExceptionToFailure(e);
    }
  }

  // ---------------------------------------------------------------------
  // Comments
  // ---------------------------------------------------------------------

  Future<List<Comment>> getComments(String targetType, String targetId) async {
    try {
      final data = await _client
          .from('comments')
          .select('*, author:profiles!comments_author_id_fkey(*)')
          .eq('target_type', targetType)
          .eq('target_id', targetId)
          .eq('is_deleted', false)
          .order('created_at', ascending: true);
      return (data as List)
          .map((e) => Comment.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw mapExceptionToFailure(e);
    }
  }

  Future<Comment> createComment({
    required String authorId,
    required String targetType,
    required String targetId,
    required String body,
  }) async {
    try {
      final data = await _client
          .from('comments')
          .insert({
            'author_id': authorId,
            'target_type': targetType,
            'target_id': targetId,
            'body': body,
          })
          .select('*, author:profiles!comments_author_id_fkey(*)')
          .single();
      return Comment.fromJson(data);
    } catch (e) {
      throw mapExceptionToFailure(e);
    }
  }

  // ---------------------------------------------------------------------
  // Votes
  // ---------------------------------------------------------------------

  Future<void> castVote({
    required String userId,
    required String targetType,
    required String targetId,
    required int value,
  }) async {
    try {
      if (value == 0) {
        await _client
            .from('votes')
            .delete()
            .eq('user_id', userId)
            .eq('target_type', targetType)
            .eq('target_id', targetId);
        return;
      }
      await _client
          .from('votes')
          .upsert({
            'user_id': userId,
            'target_type': targetType,
            'target_id': targetId,
            'value': value,
          }, onConflict: 'user_id,target_type,target_id');
    } catch (e) {
      throw mapExceptionToFailure(e);
    }
  }

  // ---------------------------------------------------------------------
  // Tags / attachments
  // ---------------------------------------------------------------------

  Future<List<Tag>> searchTags(String query) async {
    try {
      final data = await _client
          .from('tags')
          .select()
          .ilike('name', '%$query%')
          .order('name')
          .limit(10);
      return (data as List)
          .map((e) => Tag.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw mapExceptionToFailure(e);
    }
  }

  Future<String> _getOrCreateTagId(String name) async {
    final normalized = name.trim().toLowerCase();
    final existing = await _client
        .from('tags')
        .select('id')
        .eq('name', normalized)
        .maybeSingle();
    if (existing != null) return existing['id'] as String;
    final created = await _client
        .from('tags')
        .insert({'name': normalized})
        .select('id')
        .single();
    return created['id'] as String;
  }

  Future<Attachment> _uploadAttachment({
    required String ownerId,
    required String questionId,
    required File file,
  }) async {
    final ext = file.path.split('.').last.toLowerCase();
    final isPdf = ext == 'pdf';
    final path = '$ownerId/${const Uuid().v4()}.$ext';
    await _client.storage.from('attachments').upload(path, file);
    final url = _client.storage.from('attachments').getPublicUrl(path);
    final data = await _client
        .from('question_attachments')
        .insert({
          'owner_id': ownerId,
          'question_id': questionId,
          'file_url': url,
          'file_name': file.path.split('/').last,
          'file_type': isPdf ? 'pdf' : 'image',
        })
        .select()
        .single();
    return Attachment.fromJson(data);
  }
}
