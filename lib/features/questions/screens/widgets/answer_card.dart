import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/models/answer.dart';
import '../../../../core/providers/locale_provider.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/utils/extensions.dart';
import '../../../../core/widgets/user_avatar.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../providers/questions_providers.dart';
import 'comments_section.dart';
import 'vote_buttons.dart';

class AnswerCard extends ConsumerStatefulWidget {
  const AnswerCard({
    super.key,
    required this.answer,
    required this.questionId,
    required this.canMarkBest,
  });

  final Answer answer;
  final String questionId;
  final bool canMarkBest;

  @override
  ConsumerState<AnswerCard> createState() => _AnswerCardState();
}

class _AnswerCardState extends ConsumerState<AnswerCard> {
  bool _showComments = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = ref.watch(localeProvider).languageCode;
    final answer = widget.answer;

    return Card(
      color: answer.isBest
          ? context.colors.secondaryContainer.withValues(alpha: 0.3)
          : null,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                UserAvatar(
                  avatarUrl: answer.author.avatarUrl,
                  displayName: answer.author.displayName,
                  radius: 15,
                  onTap: () =>
                      context.push(Routes.userProfile(answer.author.id)),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    answer.author.displayName,
                    style: context.textStyles.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Text(
                  answer.createdAt.timeAgo(locale),
                  style: context.textStyles.bodySmall,
                ),
              ],
            ),
            if (answer.isBest)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Chip(
                  avatar: Icon(
                    Icons.check_circle_rounded,
                    size: 16,
                    color: context.colors.onSecondaryContainer,
                  ),
                  label: Text(l10n.answerBestBadge),
                  backgroundColor: context.colors.secondaryContainer,
                ),
              ),
            const SizedBox(height: 10),
            Text(answer.body, style: context.textStyles.bodyLarge),
            const SizedBox(height: 10),
            Row(
              children: [
                VoteButtons(
                  axis: Axis.horizontal,
                  votesCount: answer.votesCount,
                  myVote: answer.myVote,
                  onVote: (value) => ref
                      .read(voteControllerProvider.notifier)
                      .vote(
                        targetType: 'answer',
                        targetId: answer.id,
                        value: value,
                        questionIdToRefresh: widget.questionId,
                      ),
                ),
                const Spacer(),
                if (widget.canMarkBest && !answer.isBest)
                  TextButton(
                    onPressed: () async {
                      await ref
                          .read(questionsRepositoryProvider)
                          .selectBestAnswer(
                            questionId: widget.questionId,
                            answerId: answer.id,
                          );
                      ref.invalidate(questionAnswersProvider(widget.questionId));
                      ref.invalidate(questionDetailProvider(widget.questionId));
                    },
                    child: Text(l10n.questionMarkBestAnswer),
                  ),
                TextButton(
                  onPressed: () => setState(() => _showComments = !_showComments),
                  child: Text(l10n.commentsTitle),
                ),
              ],
            ),
            if (_showComments)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: CommentsSection(targetType: 'answer', targetId: answer.id),
              ),
          ],
        ),
      ),
    );
  }
}
