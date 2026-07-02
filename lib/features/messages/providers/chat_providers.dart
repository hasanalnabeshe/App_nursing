import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/message.dart';
import '../../../core/models/profile.dart';
import '../../../core/providers/supabase_provider.dart';
import '../data/chat_repository.dart';

final chatRepositoryProvider = Provider<ChatRepository>((ref) {
  return ChatRepository(ref.watch(supabaseClientProvider));
});

final conversationsProvider = FutureProvider<List<(Conversation, Profile)>>((
  ref,
) {
  final userId = ref.watch(currentSupabaseUserProvider)?.id;
  if (userId == null) return Future.value(const []);
  return ref.watch(chatRepositoryProvider).getConversations(userId);
});

final otherParticipantProvider = FutureProvider.family<Profile, String>((
  ref,
  conversationId,
) {
  final userId = ref.watch(currentSupabaseUserProvider)?.id;
  if (userId == null) throw StateError('Not signed in');
  return ref
      .watch(chatRepositoryProvider)
      .getOtherParticipant(conversationId, userId);
});

/// Realtime message stream for a single conversation.
final conversationMessagesProvider =
    StreamProvider.family<List<ChatMessage>, String>((ref, conversationId) {
      return ref
          .watch(chatRepositoryProvider)
          .watchMessages(conversationId)
          .map(
            (rows) => rows.map((e) => ChatMessage.fromJson(e)).toList(),
          );
    });

class ChatController extends Notifier<void> {
  @override
  void build() {}

  Future<String> openDirectConversation(String otherUserId) {
    return ref
        .read(chatRepositoryProvider)
        .getOrCreateDirectConversation(otherUserId);
  }

  Future<void> sendMessage({
    required String conversationId,
    String? body,
    File? attachment,
  }) async {
    final userId = ref.read(currentSupabaseUserProvider)?.id;
    if (userId == null) return;
    await ref
        .read(chatRepositoryProvider)
        .sendMessage(
          conversationId: conversationId,
          senderId: userId,
          body: body,
          attachment: attachment,
        );
  }

  Future<void> markRead(String conversationId) async {
    final userId = ref.read(currentSupabaseUserProvider)?.id;
    if (userId == null) return;
    await ref
        .read(chatRepositoryProvider)
        .markConversationRead(conversationId, userId);
    ref.invalidate(conversationsProvider);
  }
}

final chatControllerProvider = NotifierProvider<ChatController, void>(
  ChatController.new,
);
