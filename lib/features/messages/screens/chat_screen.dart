import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/providers/supabase_provider.dart';
import '../../../core/utils/extensions.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_indicator.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/chat_providers.dart';
import 'widgets/message_bubble.dart';

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key, required this.conversationId});

  final String conversationId;

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _textController = TextEditingController();
  final _scrollController = ScrollController();
  RealtimeChannel? _typingChannel;
  Timer? _othersTypingTimer;
  bool _othersTyping = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(chatControllerProvider.notifier).markRead(widget.conversationId);
    });
    _subscribeToTyping();
  }

  void _subscribeToTyping() {
    final client = ref.read(supabaseClientProvider);
    final userId = ref.read(currentSupabaseUserProvider)?.id;
    _typingChannel = client.channel('typing:${widget.conversationId}')
      ..onBroadcast(
        event: 'typing',
        callback: (payload) {
          if (payload['user_id'] == userId) return;
          _othersTypingTimer?.cancel();
          setState(() => _othersTyping = true);
          _othersTypingTimer = Timer(const Duration(seconds: 3), () {
            if (mounted) setState(() => _othersTyping = false);
          });
        },
      )
      ..subscribe();
  }

  void _broadcastTyping() {
    final userId = ref.read(currentSupabaseUserProvider)?.id;
    _typingChannel?.sendBroadcastMessage(
      event: 'typing',
      payload: {'user_id': userId},
    );
  }

  Future<void> _sendText() async {
    final text = _textController.text.trim();
    if (text.isEmpty) return;
    _textController.clear();
    await ref
        .read(chatControllerProvider.notifier)
        .sendMessage(conversationId: widget.conversationId, body: text);
  }

  Future<void> _sendAttachment() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked == null) return;
    await ref
        .read(chatControllerProvider.notifier)
        .sendMessage(
          conversationId: widget.conversationId,
          attachment: File(picked.path),
        );
  }

  @override
  void dispose() {
    final channel = _typingChannel;
    if (channel != null) {
      ref.read(supabaseClientProvider).removeChannel(channel);
    }
    _othersTypingTimer?.cancel();
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final otherUserAsync = ref.watch(otherParticipantProvider(widget.conversationId));
    final messagesAsync = ref.watch(
      conversationMessagesProvider(widget.conversationId),
    );
    final myId = ref.watch(currentSupabaseUserProvider)?.id;

    return Scaffold(
      appBar: AppBar(
        title: otherUserAsync.when(
          data: (user) => Row(
            children: [
              UserAvatar(
                avatarUrl: user.avatarUrl,
                displayName: user.displayName,
                radius: 16,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(user.displayName, overflow: TextOverflow.ellipsis),
                    if (_othersTyping)
                      Text(
                        l10n.messagesTyping,
                        style: context.textStyles.bodySmall,
                      ),
                  ],
                ),
              ),
            ],
          ),
          loading: () => const SizedBox.shrink(),
          error: (e, _) => const SizedBox.shrink(),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: messagesAsync.when(
              loading: () => const LoadingIndicator(),
              error: (e, _) => ErrorView(message: l10n.errorLoadFailed),
              data: (messages) {
                final ordered = messages.reversed.toList();
                return ListView.builder(
                  controller: _scrollController,
                  reverse: true,
                  padding: const EdgeInsets.all(12),
                  itemCount: ordered.length,
                  itemBuilder: (context, index) {
                    final message = ordered[index];
                    return MessageBubble(
                      message: message,
                      isMine: message.senderId == myId,
                    );
                  },
                );
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.attach_file_rounded),
                    onPressed: _sendAttachment,
                  ),
                  Expanded(
                    child: TextField(
                      controller: _textController,
                      onChanged: (_) => _broadcastTyping(),
                      decoration: InputDecoration(
                        hintText: l10n.messagesTypeHint,
                      ),
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _sendText(),
                    ),
                  ),
                  const SizedBox(width: 4),
                  IconButton.filled(
                    icon: const Icon(Icons.send_rounded),
                    onPressed: _sendText,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
