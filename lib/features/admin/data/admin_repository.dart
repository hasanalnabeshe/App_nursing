import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/exceptions.dart';
import '../../../core/models/category.dart';
import '../../../core/models/profile.dart';

class AdminStats {
  const AdminStats({
    required this.totalUsers,
    required this.totalQuestions,
    required this.totalAnswers,
    required this.pendingReports,
  });

  final int totalUsers;
  final int totalQuestions;
  final int totalAnswers;
  final int pendingReports;
}

class AdminRepository {
  AdminRepository(this._client);

  final SupabaseClient _client;

  Future<AdminStats> getStats() async {
    try {
      final users = await _client
          .from('profiles')
          .select('id')
          .count(CountOption.exact);
      final questions = await _client
          .from('questions')
          .select('id')
          .count(CountOption.exact);
      final answers = await _client
          .from('answers')
          .select('id')
          .count(CountOption.exact);
      final reports = await _client
          .from('reports')
          .select('id')
          .eq('status', 'pending')
          .count(CountOption.exact);
      return AdminStats(
        totalUsers: users.count,
        totalQuestions: questions.count,
        totalAnswers: answers.count,
        pendingReports: reports.count,
      );
    } catch (e) {
      throw mapExceptionToFailure(e);
    }
  }

  Future<List<Profile>> searchUsers(String query) async {
    try {
      final data = await _client
          .from('profiles')
          .select()
          .ilike('display_name', '%$query%')
          .order('created_at', ascending: false)
          .limit(50);
      return (data as List)
          .map((e) => Profile.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw mapExceptionToFailure(e);
    }
  }

  Future<void> setUserBanned({
    required String userId,
    required bool isBanned,
    String? reason,
  }) async {
    try {
      await _client
          .from('profiles')
          .update({'is_banned': isBanned, 'ban_reason': reason})
          .eq('id', userId);
    } catch (e) {
      throw mapExceptionToFailure(e);
    }
  }

  Future<void> setUserRole(String userId, String role) async {
    try {
      await _client.from('profiles').update({'role': role}).eq('id', userId);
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

  Future<List<Category>> getCategories() async {
    try {
      final data = await _client
          .from('categories')
          .select()
          .order('sort_order');
      return (data as List)
          .map((e) => Category.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw mapExceptionToFailure(e);
    }
  }

  Future<void> createCategory({
    required String slug,
    required String iconKey,
    required int sortOrder,
  }) async {
    try {
      await _client.from('categories').insert({
        'slug': slug,
        'icon_key': iconKey,
        'sort_order': sortOrder,
      });
    } catch (e) {
      throw mapExceptionToFailure(e);
    }
  }

  Future<void> deleteCategory(String categoryId) async {
    try {
      await _client.from('categories').delete().eq('id', categoryId);
    } catch (e) {
      throw mapExceptionToFailure(e);
    }
  }

  Future<void> broadcastNotification({
    required String title,
    required String body,
  }) async {
    try {
      final users = await _client.from('profiles').select('id');
      final ids = (users as List).map((e) => e['id'] as String).toList();
      const chunkSize = 500;
      for (var i = 0; i < ids.length; i += chunkSize) {
        final chunk = ids.sublist(
          i,
          i + chunkSize > ids.length ? ids.length : i + chunkSize,
        );
        await _client.from('notifications').insert(
          chunk
              .map(
                (id) => {
                  'user_id': id,
                  'type': 'broadcast',
                  'title': title,
                  'body': body,
                },
              )
              .toList(),
        );
      }
    } catch (e) {
      throw mapExceptionToFailure(e);
    }
  }
}
