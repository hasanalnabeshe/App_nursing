import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/route_names.dart';
import '../../../core/utils/extensions.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_indicator.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../auth/providers/auth_provider.dart';
import '../../questions/data/questions_repository.dart';
import '../../questions/providers/questions_providers.dart';
import '../../questions/screens/widgets/question_card.dart';
import 'widgets/notification_bell.dart';
import 'widgets/quick_search_bar.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  final List<QuestionSort> _sorts = const [
    QuestionSort.latest,
    QuestionSort.mostViewed,
    QuestionSort.mostActive,
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _sorts.length, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final profileAsync = ref.watch(currentProfileProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          profileAsync.maybeWhen(
            data: (p) => p != null ? l10n.homeGreeting(p.displayName) : l10n.homeTitle,
            orElse: () => l10n.homeTitle,
          ),
        ),
        actions: const [NotificationBell(), SizedBox(width: 8)],
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            Tab(text: l10n.homeTabLatest),
            Tab(text: l10n.homeTabMostViewed),
            Tab(text: l10n.homeTabMostActive),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(Routes.newQuestion),
        icon: const Icon(Icons.add_rounded),
        label: Text(l10n.questionNew),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: QuickSearchBar(hint: l10n.homeQuickSearchHint),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: _sorts
                  .map((sort) => _QuestionFeedList(sort: sort))
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuestionFeedList extends ConsumerWidget {
  const _QuestionFeedList({required this.sort});

  final QuestionSort sort;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final params = QuestionFeedParams(sort: sort);
    final questionsAsync = ref.watch(questionFeedProvider(params));

    return questionsAsync.when(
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
        return RefreshIndicator(
          onRefresh: () async => ref.invalidate(questionFeedProvider(params)),
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
            itemCount: questions.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) => QuestionCard(
              question: questions[index],
              onTap: () => context.push(
                Routes.questionDetail(questions[index].id),
              ),
            ),
          ),
        );
      },
    );
  }
}
