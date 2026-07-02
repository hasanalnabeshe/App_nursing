import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/models/notification_model.dart';
import '../../../core/router/route_names.dart';
import '../../../core/utils/extensions.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_indicator.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../questions/providers/questions_providers.dart';
import '../providers/notifications_providers.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final notificationsAsync = ref.watch(notificationsListProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.notificationsTitle),
        actions: [
          TextButton(
            onPressed: () => ref
                .read(notificationsControllerProvider.notifier)
                .markAllAsRead(),
            child: Text(l10n.notificationsMarkAllRead),
          ),
        ],
      ),
      body: notificationsAsync.when(
        loading: () => const LoadingIndicator(),
        error: (e, _) => ErrorView(message: l10n.errorLoadFailed),
        data: (items) {
          if (items.isEmpty) {
            return EmptyState(
              message: l10n.notificationsEmpty,
              icon: Icons.notifications_none_rounded,
            );
          }
          return ListView.separated(
            itemCount: items.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final n = items[index];
              return _NotificationTile(notification: n);
            },
          );
        },
      ),
    );
  }
}

class _NotificationTile extends ConsumerWidget {
  const _NotificationTile({required this.notification});

  final AppNotification notification;

  String _text(AppLocalizations l10n) {
    final name = notification.actor?.displayName ?? '';
    return switch (notification.type) {
      AppNotificationType.newAnswer => l10n.notifNewAnswer(name),
      AppNotificationType.newMessage => l10n.notifNewMessage(name),
      AppNotificationType.postLiked => l10n.notifPostLiked(name),
      AppNotificationType.commentReply => l10n.notifCommentReply(name),
      AppNotificationType.bestAnswerSelected => l10n.notifBestAnswerSelected,
      AppNotificationType.newFollower => l10n.notifNewFollower(name),
      AppNotificationType.broadcast => notification.body ?? notification.title ?? '',
    };
  }

  Future<void> _handleTap(BuildContext context, WidgetRef ref) async {
    ref.read(notificationsControllerProvider.notifier).markAsRead(notification.id);
    switch (notification.type) {
      case AppNotificationType.newAnswer:
      case AppNotificationType.postLiked:
      case AppNotificationType.commentReply:
      case AppNotificationType.bestAnswerSelected:
        final targetId = notification.targetId;
        if (targetId == null) return;
        final questionId = notification.targetType == 'answer'
            ? await ref
                  .read(questionsRepositoryProvider)
                  .getQuestionIdForAnswer(targetId)
            : targetId;
        if (questionId != null && context.mounted) {
          context.push(Routes.questionDetail(questionId));
        }
      case AppNotificationType.newMessage:
        if (notification.targetId != null) {
          context.push(Routes.chat(notification.targetId!));
        }
      case AppNotificationType.newFollower:
        if (notification.actor != null) {
          context.push(Routes.userProfile(notification.actor!.id));
        }
      case AppNotificationType.broadcast:
        break;
    }
  }

  IconData get _icon => switch (notification.type) {
    AppNotificationType.newAnswer => Icons.question_answer_rounded,
    AppNotificationType.newMessage => Icons.mail_rounded,
    AppNotificationType.postLiked => Icons.thumb_up_rounded,
    AppNotificationType.commentReply => Icons.comment_rounded,
    AppNotificationType.bestAnswerSelected => Icons.emoji_events_rounded,
    AppNotificationType.newFollower => Icons.person_add_rounded,
    AppNotificationType.broadcast => Icons.campaign_rounded,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return ListTile(
      onTap: () => _handleTap(context, ref),
      tileColor: notification.isRead
          ? null
          : context.colors.primaryContainer.withValues(alpha: 0.25),
      leading: notification.actor != null
          ? UserAvatar(
              avatarUrl: notification.actor!.avatarUrl,
              displayName: notification.actor!.displayName,
            )
          : CircleAvatar(
              backgroundColor: context.colors.primaryContainer,
              child: Icon(_icon, color: context.colors.onPrimaryContainer),
            ),
      title: Text(_text(l10n)),
      subtitle: Text(notification.createdAt.toLocal().toString()),
    );
  }
}
