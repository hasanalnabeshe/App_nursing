import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../../core/errors/exceptions.dart';
import '../../../core/models/badge.dart';
import '../../../core/models/profile.dart';

class ProfileStats {
  const ProfileStats({
    required this.questionsCount,
    required this.answersCount,
    required this.followersCount,
    required this.followingCount,
  });

  final int questionsCount;
  final int answersCount;
  final int followersCount;
  final int followingCount;
}

class ProfileRepository {
  ProfileRepository(this._client);

  final SupabaseClient _client;

  Future<Profile?> getProfile(String userId) async {
    try {
      final data = await _client
          .from('profiles')
          .select()
          .eq('id', userId)
          .maybeSingle();
      return data == null ? null : Profile.fromJson(data);
    } catch (e) {
      throw mapExceptionToFailure(e);
    }
  }

  Future<List<Profile>> getLeaderboard({int limit = 50}) async {
    try {
      final data = await _client
          .from('profiles')
          .select()
          .eq('is_banned', false)
          .order('points', ascending: false)
          .limit(limit);
      return (data as List)
          .map((e) => Profile.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw mapExceptionToFailure(e);
    }
  }

  Future<ProfileStats> getStats(String userId) async {
    try {
      final questions = await _client
          .from('questions')
          .select('id')
          .eq('author_id', userId)
          .eq('is_deleted', false)
          .count(CountOption.exact);
      final answers = await _client
          .from('answers')
          .select('id')
          .eq('author_id', userId)
          .eq('is_deleted', false)
          .count(CountOption.exact);
      final followers = await _client
          .from('follows')
          .select('follower_id')
          .eq('following_id', userId)
          .count(CountOption.exact);
      final following = await _client
          .from('follows')
          .select('following_id')
          .eq('follower_id', userId)
          .count(CountOption.exact);

      return ProfileStats(
        questionsCount: questions.count,
        answersCount: answers.count,
        followersCount: followers.count,
        followingCount: following.count,
      );
    } catch (e) {
      throw mapExceptionToFailure(e);
    }
  }

  Future<bool> isFollowing(String currentUserId, String targetUserId) async {
    try {
      final data = await _client
          .from('follows')
          .select()
          .eq('follower_id', currentUserId)
          .eq('following_id', targetUserId)
          .maybeSingle();
      return data != null;
    } catch (e) {
      throw mapExceptionToFailure(e);
    }
  }

  Future<void> follow(String currentUserId, String targetUserId) async {
    try {
      await _client.from('follows').insert({
        'follower_id': currentUserId,
        'following_id': targetUserId,
      });
    } catch (e) {
      throw mapExceptionToFailure(e);
    }
  }

  Future<void> unfollow(String currentUserId, String targetUserId) async {
    try {
      await _client
          .from('follows')
          .delete()
          .eq('follower_id', currentUserId)
          .eq('following_id', targetUserId);
    } catch (e) {
      throw mapExceptionToFailure(e);
    }
  }

  Future<List<AppBadge>> getUserBadges(String userId) async {
    try {
      final data = await _client
          .from('user_badges')
          .select('awarded_at, badge:badges(*)')
          .eq('user_id', userId)
          .order('awarded_at', ascending: false);
      return (data as List)
          .map(
            (e) => AppBadge.fromJson({
              ...e['badge'] as Map<String, dynamic>,
              'awarded_at': e['awarded_at'],
            }),
          )
          .toList();
    } catch (e) {
      throw mapExceptionToFailure(e);
    }
  }

  Future<Profile> updateProfile({
    required String userId,
    String? displayName,
    String? username,
    String? bio,
    String? university,
    int? studyYear,
    String? country,
    String? avatarUrl,
  }) async {
    try {
      final payload = <String, dynamic>{
        if (displayName != null) 'display_name': displayName,
        if (username != null) 'username': username,
        if (bio != null) 'bio': bio,
        if (university != null) 'university': university,
        if (studyYear != null) 'study_year': studyYear,
        if (country != null) 'country': country,
        if (avatarUrl != null) 'avatar_url': avatarUrl,
      };
      final data = await _client
          .from('profiles')
          .update(payload)
          .eq('id', userId)
          .select()
          .single();
      return Profile.fromJson(data);
    } catch (e) {
      throw mapExceptionToFailure(e);
    }
  }

  Future<String> uploadAvatar(String userId, File file) async {
    try {
      final ext = file.path.split('.').last;
      final path = '$userId/${const Uuid().v4()}.$ext';
      await _client.storage
          .from('avatars')
          .upload(
            path,
            file,
            fileOptions: const FileOptions(upsert: true),
          );
      return _client.storage.from('avatars').getPublicUrl(path);
    } catch (e) {
      throw mapExceptionToFailure(e);
    }
  }
}
