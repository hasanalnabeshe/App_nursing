import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers/locale_provider.dart';
import '../../../core/router/route_names.dart';
import '../../../core/utils/category_localizer.dart';
import '../../../core/utils/extensions.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_indicator.dart';
import '../../../core/widgets/tag_chip.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/questions_providers.dart';
import 'widgets/answer_card.dart';
import 'widgets/attachments_gallery.dart';
import 'widgets/comments_section.dart';
import 'widgets/report_dialog.dart';
import 'widgets/vote_buttons.dart';

class QuestionDetailScreen extends ConsumerStatefulWidget {
  const QuestionDetailScreen({super.key, required this.questionId});

  final String questionId;

  @override
  ConsumerState<QuestionDetailScreen> createState() =>
      _QuestionDetailScreenState();
}

class _QuestionDetailScreenState extends ConsumerState<QuestionDetailScreen> {
  final _answerController = TextEditingController();
  bool _isSubmittingAnswer = false;
  bool _viewCounted = false;

  @override
  void dispose() {
    _answerController.dispose();
    super.dispose();
  }

  Future<void> _submitAnswer() async {
    final text = _answerController.text.trim();
    final userId = ref.read(currentSupabaseUserProvider)?.id;
    if (text.isEmpty || userId == null) return;
    setState(() => _isSubmittingAnswer = true);
    try {
      await ref
          .read(questionsRepositoryProvider)
          .createAnswer(
            questionId: widget.questionId,
            authorId: userId,
            body: text,
          );
      _answerController.clear();
      ref.invalidate(questionAnswersProvider(widget.questionId));
      ref.invalidate(questionDetailProvider(widget.questionId));
    } finally {
      if (mounted) setState(() => _isSubmittingAnswer = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final questionAsync = ref.watch(questionDetailProvider(widget.questionId));
    final answersAsync = ref.watch(questionAnswersProvider(widget.questionId));
    final myUserId = ref.watch(currentSupabaseUserProvider)?.id;
    final locale = ref.watch(localeProvider).languageCode;

    if (questionAsync.hasValue && !_viewCounted) {
      _viewCounted = true;
      Future.microtask(
        () => ref
            .read(questionsRepositoryProvider)
            .incrementViews(widget.questionId),
      );
    }

    return Scaffold(
      appBar: AppBar(
        actions: [
          questionAsync.maybeWhen(
            data: (q) => IconButton(
              icon: Icon(
                q.isSaved ? Icons.bookmark_rounded : Icons.bookmark_outline_rounded,
              ),
              onPressed: () => ref
                  .read(savePostControllerProvider.notifier)
                  .toggle(q.id, q.isSaved),
            ),
            orElse: () => const SizedBox.shrink(),
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'report') {
                showReportDialog(
                  context,
                  ref,
                  targetType: 'question',
                  targetId: widget.questionId,
                );
              } else if (value == 'delete') {
                ref
                    .read(questionsRepositoryProvider)
                    .deleteQuestion(widget.questionId)
                    .then((_) {
                      if (context.mounted) context.pop();
                    });
              }
            },
            itemBuilder: (context) {
              final question = questionAsync.valueOrNull;
              final isOwner = question?.author.id == myUserId;
              return [
                if (isOwner)
                  PopupMenuItem(
                    value: 'delete',
                    child: Text(l10n.questionDelete),
                  ),
                if (!isOwner)
                  PopupMenuItem(
                    value: 'report',
                    child: Text(l10n.actionReport),
                  ),
              ];
            },
          ),
        ],
      ),
      body: questionAsync.when(
        loading: () => const LoadingIndicator(),
        error: (e, _) => ErrorView(
          message: l10n.errorLoadFailed,
          retryLabel: l10n.actionRetry,
          onRetry: () => ref.invalidate(questionDetailProvider(widget.questionId)),
        ),
        data: (question) {
          final isOwner = question.author.id == myUserId;
          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        VoteButtons(
                          votesCount: question.votesCount,
                          myVote: question.myVote,
                          onVote: (value) => ref
                              .read(voteControllerProvider.notifier)
                              .vote(
                                targetType: 'question',
                                targetId: question.id,
                                value: value,
                              ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                question.title,
                                style: context.textStyles.headlineSmall,
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  UserAvatar(
                                    avatarUrl: question.author.avatarUrl,
                                    displayName: question.author.displayName,
                                    radius: 14,
                                    onTap: () => context.push(
                                      Routes.userProfile(question.author.id),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      question.author.displayName,
                                      style: context.textStyles.bodyMedium,
                                    ),
                                  ),
                                  Text(
                                    question.createdAt.timeAgo(locale),
                                    style: context.textStyles.bodySmall,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Text(question.body, style: context.textStyles.bodyLarge),
                              if (question.attachments.isNotEmpty) ...[
                                const SizedBox(height: 12),
                                AttachmentsGallery(attachments: question.attachments),
                              ],
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  if (question.category != null)
                                    TagChip(
                                      label: localizedCategoryName(
                                        l10n,
                                        question.category!.slug,
                                      ),
                                      selected: true,
                                    ),
                                  ...question.tags.map((t) => TagChip(label: t.name)),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                l10n.questionViews(question.viewsCount),
                                style: context.textStyles.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    CommentsSection(targetType: 'question', targetId: question.id),
                    const Divider(height: 32),
                    Text(
                      l10n.questionAnswersCount(question.answersCount),
                      style: context.textStyles.titleMedium,
                    ),
                    const SizedBox(height: 12),
                    answersAsync.when(
                      loading: () => const LoadingIndicator(),
                      error: (e, _) => ErrorView(message: l10n.errorLoadFailed),
                      data: (answers) {
                        if (answers.isEmpty) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Text(
                              l10n.questionNoAnswers,
                              style: context.textStyles.bodyMedium,
                            ),
                          );
                        }
                        return Column(
                          children: answers
                              .map(
                                (a) => Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: AnswerCard(
                                    answer: a,
                                    questionId: question.id,
                                    canMarkBest: isOwner,
                                  ),
                                ),
                              )
                              .toList(),
                        );
                      },
                    ),
                    const SizedBox(height: 80),
                  ],
                ),
              ),
              if (!question.isLocked)
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _answerController,
                            decoration: InputDecoration(hintText: l10n.answerHint),
                            minLines: 1,
                            maxLines: 4,
                          ),
                        ),
                        const SizedBox(width: 6),
                        IconButton.filled(
                          icon: _isSubmittingAnswer
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation(Colors.white),
                                  ),
                                )
                              : const Icon(Icons.send_rounded),
                          onPressed: _isSubmittingAnswer ? null : _submitAnswer,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
