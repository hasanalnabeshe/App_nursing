import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/category.dart';
import '../../../core/models/profile.dart';
import '../../../core/providers/supabase_provider.dart';
import '../../auth/providers/auth_provider.dart';
import '../data/admin_repository.dart';

final adminRepositoryProvider = Provider<AdminRepository>((ref) {
  return AdminRepository(ref.watch(supabaseClientProvider));
});

final isCurrentUserStaffProvider = Provider<bool>((ref) {
  return ref.watch(currentProfileProvider).valueOrNull?.isStaff ?? false;
});

final adminStatsProvider = FutureProvider<AdminStats>((ref) {
  return ref.watch(adminRepositoryProvider).getStats();
});

final adminUserSearchProvider = FutureProvider.family<List<Profile>, String>((
  ref,
  query,
) {
  return ref.watch(adminRepositoryProvider).searchUsers(query);
});

final adminCategoriesProvider = FutureProvider<List<Category>>((ref) {
  return ref.watch(adminRepositoryProvider).getCategories();
});

class AdminActionsController extends Notifier<void> {
  @override
  void build() {}

  Future<void> toggleBan(String userId, bool ban, {String? reason}) async {
    await ref
        .read(adminRepositoryProvider)
        .setUserBanned(userId: userId, isBanned: ban, reason: reason);
  }

  Future<void> broadcast({required String title, required String body}) {
    return ref
        .read(adminRepositoryProvider)
        .broadcastNotification(title: title, body: body);
  }

  Future<void> deleteCategory(String id) {
    return ref.read(adminRepositoryProvider).deleteCategory(id);
  }

  Future<void> createCategory({
    required String slug,
    required String iconKey,
    required int sortOrder,
  }) {
    return ref
        .read(adminRepositoryProvider)
        .createCategory(slug: slug, iconKey: iconKey, sortOrder: sortOrder);
  }
}

final adminActionsControllerProvider =
    NotifierProvider<AdminActionsController, void>(AdminActionsController.new);
