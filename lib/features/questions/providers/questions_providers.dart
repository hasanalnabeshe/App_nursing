import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/answer.dart';
import '../../../core/models/comment.dart';
import '../../../core/models/question.dart';
import '../../../core/providers/supabase_provider.dart';
import '../data/questions_repository.dart';

final questionsRepositoryProvider = Provider<QuestionsRepository>((ref) {
  return QuestionsRepository(ref.watch(supabaseClientProvider));
});

class QuestionFeedParams {
  const QuestionFeedParams({
    this.categorySlug,
    this.tagName,
    this.searchQuery,
    this.language,
    this.sort = QuestionSort.latest,
  });

  final String? categorySlug;
  final String? tagName;
  final String? searchQuery;
  final String? language;
  final QuestionSort sort;

  @override
  bool operator ==(Object other) =>
      other is QuestionFeedParams &&
      other.categorySlug == categorySlug &&
      other.tagName == tagName &&
      other.searchQuery == searchQuery &&
      other.language == language &&
      other.sort == sort;

  @override
  int get hashCode =>
      Object.hash(categorySlug, tagName, searchQuery, language, sort);
}

final questionFeedProvider = FutureProvider.family<List<Question>, QuestionFeedParams>((
  ref,
  params,
) {
  final viewerId = ref.watch(currentSupabaseUserProvider)?.id;
  return ref
      .watch(questionsRepositoryProvider)
      .getQuestions(
        categorySlug: params.categorySlug,
        tagName: params.tagName,
        searchQuery: params.searchQuery,
        language: params.language,
        sort: params.sort,
        viewerId: viewerId,
      );
});

final questionDetailProvider = FutureProvider.family<Question, String>((
  ref,
  questionId,
) {
  final viewerId = ref.watch(currentSupabaseUserProvider)?.id;
  return ref
      .watch(questionsRepositoryProvider)
      .getQuestionById(questionId, viewerId: viewerId);
});

final questionAnswersProvider = FutureProvider.family<List<Answer>, String>((
  ref,
  questionId,
) {
  final viewerId = ref.watch(currentSupabaseUserProvider)?.id;
  return ref
      .watch(questionsRepositoryProvider)
      .getAnswers(questionId, viewerId: viewerId);
});

final commentsProvider =
    FutureProvider.family<List<Comment>, (String targetType, String targetId)>((
      ref,
      target,
    ) {
      return ref
          .watch(questionsRepositoryProvider)
          .getComments(target.$1, target.$2);
    });

final questionsByAuthorProvider = FutureProvider.family<List<Question>, String>((
  ref,
  authorId,
) {
  final viewerId = ref.watch(currentSupabaseUserProvider)?.id;
  return ref
      .watch(questionsRepositoryProvider)
      .getQuestionsByAuthor(authorId, viewerId: viewerId);
});

final answersByAuthorProvider = FutureProvider.family<List<Answer>, String>((
  ref,
  authorId,
) {
  return ref.watch(questionsRepositoryProvider).getAnswersByAuthor(authorId);
});

final savedQuestionsProvider = FutureProvider.family<List<Question>, String>((
  ref,
  userId,
) {
  return ref.watch(questionsRepositoryProvider).getSavedQuestions(userId);
});

/// Casts / clears the current user's vote on a question or answer and
/// refreshes the relevant providers so vote counts stay in sync.
class VoteController extends Notifier<void> {
  @override
  void build() {}

  Future<void> vote({
    required String targetType,
    required String targetId,
    required int value,
    String? questionIdToRefresh,
  }) async {
    final userId = ref.read(currentSupabaseUserProvider)?.id;
    if (userId == null) return;
    await ref
        .read(questionsRepositoryProvider)
        .castVote(
          userId: userId,
          targetType: targetType,
          targetId: targetId,
          value: value,
        );
    if (targetType == 'question') {
      ref.invalidate(questionDetailProvider(targetId));
    } else if (questionIdToRefresh != null) {
      ref.invalidate(questionAnswersProvider(questionIdToRefresh));
    }
  }
}

final voteControllerProvider = NotifierProvider<VoteController, void>(
  VoteController.new,
);

class SavePostController extends Notifier<void> {
  @override
  void build() {}

  Future<void> toggle(String questionId, bool currentlySaved) async {
    final userId = ref.read(currentSupabaseUserProvider)?.id;
    if (userId == null) return;
    await ref
        .read(questionsRepositoryProvider)
        .toggleSavePost(
          userId: userId,
          questionId: questionId,
          save: !currentlySaved,
        );
    ref.invalidate(questionDetailProvider(questionId));
    ref.invalidate(savedQuestionsProvider(userId));
  }
}

final savePostControllerProvider = NotifierProvider<SavePostController, void>(
  SavePostController.new,
);
