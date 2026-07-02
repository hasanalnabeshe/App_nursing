import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/route_names.dart';
import '../../../core/utils/category_localizer.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_indicator.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../questions/providers/questions_providers.dart';
import '../../questions/screens/widgets/question_card.dart';

class CategoryQuestionsScreen extends ConsumerWidget {
  const CategoryQuestionsScreen({super.key, required this.slug});

  final String slug;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final params = QuestionFeedParams(categorySlug: slug);
    final questionsAsync = ref.watch(questionFeedProvider(params));

    return Scaffold(
      appBar: AppBar(title: Text(localizedCategoryName(l10n, slug))),
      body: questionsAsync.when(
        loading: () => const LoadingIndicator(),
        error: (e, _) => ErrorView(
          message: l10n.errorLoadFailed,
          retryLabel: l10n.actionRetry,
          onRetry: () => ref.invalidate(questionFeedProvider(params)),
        ),
        data: (questions) {
          if (questions.isEmpty) {
            return EmptyState(
              message: l10n.questionNoAnswers,
              icon: Icons.question_answer_outlined,
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: questions.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) => QuestionCard(
              question: questions[index],
              onTap: () =>
                  context.push(Routes.questionDetail(questions[index].id)),
            ),
          );
        },
      ),
    );
  }
}
