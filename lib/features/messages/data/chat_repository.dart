import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../../core/errors/exceptions.dart';
import '../../../core/models/message.dart';
import '../../../core/models/profile.dart';

class ChatRepository {
  ChatRepository(this._client);

  final SupabaseClient _client;

  Future<String> getOrCreateDirectConversation(String otherUserId) async {
    try {
      final id = await _client.rpc(
        'get_or_create_direct_conversation',
        params: {'p_other_user': otherUserId},
      );
      return id as String;
    } catch (e) {
      throw mapExceptionToFailure(e);
    }
  }

  /// Conversations for [userId], newest first, with the other participant's
  /// profile and a preview of the latest message resolved client-side.
  Future<List<(Conversation, Profile)>> getConversations(String userId) async {
    try {
      final participantRows = await _client
          .from('conversation_participants')
          .select('conversation_id, last_read_at')
          .eq('user_id', userId);

      final conversationIds = (participantRows as List)
          .map((e) => e['conversation_id'] as String)
          .toList();
      if (conversationIds.isEmpty) return [];

      final lastReadByConversation = {
        for (final row in participantRows)
          row['conversation_id'] as String: DateTime.parse(
            row['last_read_at'] as String,
          ),
      };

      final conversations = await _client
          .from('conversations')
          .select('id, last_message_at')
          .inFilter('id', conversationIds)
          .order('last_message_at', ascending: false);

      final otherParticipants = await _client
          .from('conversation_participants')
          .select('conversation_id, user:profiles(*)')
          .inFilter('conversation_id', conversationIds)
          .neq('user_id', userId);

      final otherByConversation = {
        for (final row in otherParticipants as List)
          row['conversation_id'] as String: Profile.fromJson(
            row['user'] as Map<String, dynamic>,
          ),
      };

      final lastMessages = await _client
          .from('messages')
          .select('conversation_id, body, created_at, sender_id')
          .inFilter('conversation_id', conversationIds)
          .order('created_at', ascending: false);

      final previewByConversation = <String, String?>{};
      final unreadByConversation = <String, int>{};
      for (final row in lastMessages as List) {
        final convId = row['conversation_id'] as String;
        previewByConversation.putIfAbsent(convId, () => row['body'] as String?);
        final createdAt = DateTime.parse(row['created_at'] as String);
        final lastRead = lastReadByConversation[convId];
        final isFromOther = row['sender_id'] != userId;
        if (isFromOther && (lastRead == null || createdAt.isAfter(lastRead))) {
          unreadByConversation[convId] = (unreadByConversation[convId] ?? 0) + 1;
        }
      }

      final result = <(Conversation, Profile)>[];
      for (final row in conversations as List) {
        final id = row['id'] as String;
        final other = otherByConversation[id];
        if (other == null) continue;
        result.add((
          Conversation(
            id: id,
            lastMessageAt: DateTime.parse(row['last_message_at'] as String),
            otherParticipantId: other.id,
            lastMessagePreview: previewByConversation[id],
            unreadCount: unreadByConversation[id] ?? 0,
          ),
          other,
        ));
      }
      return result;
    } catch (e) {
      throw mapExceptionToFailure(e);
    }
  }

  Future<Profile> getOtherParticipant(
    String conversationId,
    String selfId,
  ) async {
    try {
      final data = await _client
          .from('conversation_participants')
          .select('user:profiles(*)')
          .eq('conversation_id', conversationId)
          .neq('user_id', selfId)
          .single();
      return Profile.fromJson(data['user'] as Map<String, dynamic>);
    } catch (e) {
      throw mapExceptionToFailure(e);
    }
  }

  Future<List<ChatMessage>> getMessages(
    String conversationId, {
    int limit = 50,
  }) async {
    try {
      final data = await _client
          .from('messages')
          .select()
          .eq('conversation_id', conversationId)
          .order('created_at', ascending: false)
          .limit(limit);
      return (data as List)
          .map((e) => ChatMessage.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw mapExceptionToFailure(e);
    }
  }

  Stream<List<Map<String, dynamic>>> watchMessages(String conversationId) {
    return _client
        .from('messages')
        .stream(primaryKey: ['id'])
        .eq('conversation_id', conversationId)
        .order('created_at');
  }

  Future<void> sendMessage({
    required String conversationId,
    required String senderId,
    String? body,
    File? attachment,
  }) async {
    try {
      String? attachmentUrl;
      String? attachmentType;
      if (attachment != null) {
        final ext = attachment.path.split('.').last.toLowerCase();
        final isImage = ['jpg', 'jpeg', 'png', 'gif', 'webp'].contains(ext);
        final path = '$conversationId/${const Uuid().v4()}.$ext';
        await _client.storage.from('chat-media').upload(path, attachment);
        attachmentUrl = await _client.storage
            .from('chat-media')
            .createSignedUrl(path, 60 * 60 * 24 * 7);
        attachmentType = isImage ? 'image' : 'file';
      }
      await _client.from('messages').insert({
        'conversation_id': conversationId,
        'sender_id': senderId,
        'body': body,
        'attachment_url': attachmentUrl,
        'attachment_type': attachmentType,
      });
    } catch (e) {
      throw mapExceptionToFailure(e);
    }
  }

  Future<void> markConversationRead(String conversationId, String userId) async {
    try {
      await _client
          .from('conversation_participants')
          .update({'last_read_at': DateTime.now().toIso8601String()})
          .eq('conversation_id', conversationId)
          .eq('user_id', userId);
    } catch (_) {
      // Non-critical.
    }
  }
}
