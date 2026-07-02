import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/route_names.dart';
import '../../../core/utils/extensions.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_indicator.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../providers/chat_providers.dart';

class ConversationsListScreen extends ConsumerWidget {
  const ConversationsListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final conversationsAsync = ref.watch(conversationsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.messagesTitle)),
      body: conversationsAsync.when(
        loading: () => const LoadingIndicator(),
        error: (e, _) => ErrorView(
          message: l10n.errorLoadFailed,
          retryLabel: l10n.actionRetry,
          onRetry: () => ref.invalidate(conversationsProvider),
        ),
        data: (conversations) {
          if (conversations.isEmpty) {
            return EmptyState(
              message: l10n.messagesNoConversations,
              icon: Icons.mail_outline_rounded,
            );
          }
          return ListView.separated(
            itemCount: conversations.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final (conversation, otherUser) = conversations[index];
              return ListTile(
                onTap: () => context.push(Routes.chat(conversation.id)),
                leading: UserAvatar(
                  avatarUrl: otherUser.avatarUrl,
                  displayName: otherUser.displayName,
                ),
                title: Text(otherUser.displayName),
                subtitle: Text(
                  conversation.lastMessagePreview ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: conversation.unreadCount > 0
                    ? CircleAvatar(
                        radius: 10,
                        backgroundColor: context.colors.primary,
                        child: Text(
                          '${conversation.unreadCount}',
                          style: TextStyle(
                            fontSize: 11,
                            color: context.colors.onPrimary,
                          ),
                        ),
                      )
                    : null,
              );
            },
          );
        },
      ),
    );
  }
}
