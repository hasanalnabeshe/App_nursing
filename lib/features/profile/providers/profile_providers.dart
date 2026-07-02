import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/badge.dart';
import '../../../core/models/profile.dart';
import '../../../core/providers/supabase_provider.dart';
import '../../auth/providers/auth_provider.dart';
import '../data/profile_repository.dart';

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  return ProfileRepository(ref.watch(supabaseClientProvider));
});

final leaderboardProvider = FutureProvider<List<Profile>>((ref) {
  return ref.watch(profileRepositoryProvider).getLeaderboard();
});

final profileByIdProvider = FutureProvider.family<Profile?, String>((
  ref,
  userId,
) {
  return ref.watch(profileRepositoryProvider).getProfile(userId);
});

final profileStatsProvider = FutureProvider.family<ProfileStats, String>((
  ref,
  userId,
) {
  return ref.watch(profileRepositoryProvider).getStats(userId);
});

final userBadgesProvider = FutureProvider.family<List<AppBadge>, String>((
  ref,
  userId,
) {
  return ref.watch(profileRepositoryProvider).getUserBadges(userId);
});

final isFollowingProvider = FutureProvider.family<bool, String>((
  ref,
  targetUserId,
) async {
  final currentUser = ref.watch(currentSupabaseUserProvider);
  if (currentUser == null || currentUser.id == targetUserId) return false;
  return ref
      .watch(profileRepositoryProvider)
      .isFollowing(currentUser.id, targetUserId);
});

class FollowController extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncValue.data(null);

  Future<void> toggleFollow(String targetUserId, bool currentlyFollowing) async {
    final currentUser = ref.read(currentSupabaseUserProvider);
    if (currentUser == null) return;
    state = const AsyncValue.loading();
    final repository = ref.read(profileRepositoryProvider);
    state = await AsyncValue.guard(() async {
      if (currentlyFollowing) {
        await repository.unfollow(currentUser.id, targetUserId);
      } else {
        await repository.follow(currentUser.id, targetUserId);
      }
      ref.invalidate(isFollowingProvider(targetUserId));
      ref.invalidate(profileStatsProvider(targetUserId));
    });
  }
}

final followControllerProvider =
    NotifierProvider<FollowController, AsyncValue<void>>(
      FollowController.new,
    );

class EditProfileController extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncValue.data(null);

  Future<bool> save({
    required String displayName,
    String? bio,
    String? university,
    int? studyYear,
    String? country,
    File? newAvatar,
  }) async {
    final currentUser = ref.read(currentSupabaseUserProvider);
    if (currentUser == null) return false;
    state = const AsyncValue.loading();
    final repository = ref.read(profileRepositoryProvider);
    final result = await AsyncValue.guard(() async {
      String? avatarUrl;
      if (newAvatar != null) {
        avatarUrl = await repository.uploadAvatar(currentUser.id, newAvatar);
      }
      await repository.updateProfile(
        userId: currentUser.id,
        displayName: displayName,
        bio: bio,
        university: university,
        studyYear: studyYear,
        country: country,
        avatarUrl: avatarUrl,
      );
      ref.invalidate(currentProfileProvider);
      ref.invalidate(profileByIdProvider(currentUser.id));
    });
    state = result;
    return !result.hasError;
  }
}

final editProfileControllerProvider =
    NotifierProvider<EditProfileController, AsyncValue<void>>(
      EditProfileController.new,
    );
