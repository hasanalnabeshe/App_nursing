import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/notification_model.dart';
import '../../../core/providers/supabase_provider.dart';
import '../data/notifications_repository.dart';

final notificationsRepositoryProvider = Provider<NotificationsRepository>((
  ref,
) {
  return NotificationsRepository(ref.watch(supabaseClientProvider));
});

/// Realtime stream of raw notification rows for the current user, used to
/// derive the unread badge count and to refresh the notifications list.
final notificationsStreamProvider = StreamProvider<List<Map<String, dynamic>>>((
  ref,
) {
  final userId = ref.watch(currentSupabaseUserProvider)?.id;
  if (userId == null) return const Stream.empty();
  return ref.watch(notificationsRepositoryProvider).watchNotifications(userId);
});

final unreadNotificationsCountProvider = Provider<int>((ref) {
  final rows = ref.watch(notificationsStreamProvider).valueOrNull;
  if (rows == null) return 0;
  return rows.where((e) => e['is_read'] == false).length;
});

final notificationsListProvider = FutureProvider<List<AppNotification>>((
  ref,
) {
  // Re-fetch (with joined actor profiles) whenever the realtime stream
  // reports a change.
  ref.watch(notificationsStreamProvider);
  final userId = ref.watch(currentSupabaseUserProvider)?.id;
  if (userId == null) return Future.value(const []);
  return ref.watch(notificationsRepositoryProvider).getNotifications(userId);
});

class NotificationsController extends Notifier<void> {
  @override
  void build() {}

  Future<void> markAsRead(String id) async {
    await ref.read(notificationsRepositoryProvider).markAsRead(id);
  }

  Future<void> markAllAsRead() async {
    final userId = ref.read(currentSupabaseUserProvider)?.id;
    if (userId == null) return;
    await ref.read(notificationsRepositoryProvider).markAllAsRead(userId);
  }
}

final notificationsControllerProvider =
    NotifierProvider<NotificationsController, void>(
      NotificationsController.new,
    );
