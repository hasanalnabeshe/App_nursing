import 'package:flutter/material.dart';

import '../../../../core/models/question.dart';
import '../../../../core/providers/locale_provider.dart';
import '../../../../core/utils/category_localizer.dart';
import '../../../../core/utils/extensions.dart';
import '../../../../core/widgets/tag_chip.dart';
import '../../../../core/widgets/user_avatar.dart';
import '../../../../l10n/gen/app_localizations.dart';

class QuestionCard extends StatelessWidget {
  const QuestionCard({super.key, required this.question, this.onTap});

  final Question question;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  UserAvatar(
                    avatarUrl: question.author.avatarUrl,
                    displayName: question.author.displayName,
                    radius: 15,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      question.author.displayName,
                      style: context.textStyles.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    question.createdAt.timeAgo(
                      _timeagoLocale(context.watchLocale),
                    ),
                    style: context.textStyles.bodySmall,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                question.title,
                style: context.textStyles.titleMedium,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 6),
              Text(
                question.body,
                style: context.textStyles.bodyMedium,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              if (question.tags.isNotEmpty) ...[
                const SizedBox(height: 10),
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
              ],
              const SizedBox(height: 10),
              Row(
                children: [
                  Icon(
                    Icons.arrow_upward_rounded,
                    size: 16,
                    color: context.colors.outline,
                  ),
                  const SizedBox(width: 3),
                  Text('${question.votesCount}', style: context.textStyles.bodySmall),
                  const SizedBox(width: 14),
                  Icon(
                    Icons.forum_outlined,
                    size: 16,
                    color: context.colors.outline,
                  ),
                  const SizedBox(width: 3),
                  Text(
                    l10n.questionAnswersCount(question.answersCount),
                    style: context.textStyles.bodySmall,
                  ),
                  const SizedBox(width: 14),
                  Icon(
                    Icons.visibility_outlined,
                    size: 16,
                    color: context.colors.outline,
                  ),
                  const SizedBox(width: 3),
                  Text(
                    l10n.questionViews(question.viewsCount),
                    style: context.textStyles.bodySmall,
                  ),
                  const Spacer(),
                  if (question.bestAnswerId != null)
                    Icon(
                      Icons.verified_rounded,
                      size: 18,
                      color: context.colors.secondary,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _timeagoLocale(String appLocale) =>
    appLocale == 'ar' ? 'ar' : (appLocale == 'de' ? 'de' : 'en');

extension on BuildContext {
  // Small helper kept local to avoid importing Riverpod's WidgetRef here;
  // callers wrap this widget within a Consumer where needed.
  String get watchLocale => Localizations.localeOf(this).languageCode;
}
