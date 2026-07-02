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
import '../../questions/providers/questions_providers.dart';
import '../../questions/screens/widgets/question_card.dart';
import '../providers/profile_providers.dart';
import 'widgets/badges_grid.dart';
import 'widgets/profile_header.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key, this.userId});

  /// `null` means "the signed-in user's own profile".
  final String? userId;

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final signedInUserId = ref.watch(currentSupabaseUserProvider)?.id;
    final userId = widget.userId ?? signedInUserId;

    if (userId == null) {
      return const SizedBox.shrink();
    }
    final isOwnProfile = userId == signedInUserId;

    final profileAsync = ref.watch(profileByIdProvider(userId));
    final statsAsync = ref.watch(profileStatsProvider(userId));

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.profileTitle),
        actions: [
          if (isOwnProfile)
            IconButton(
              icon: const Icon(Icons.settings_outlined),
              onPressed: () => context.push(Routes.settings),
            ),
        ],
      ),
      body: profileAsync.when(
        loading: () => const LoadingIndicator(),
        error: (e, _) => ErrorView(message: l10n.errorLoadFailed),
        data: (profile) {
          if (profile == null) {
            return EmptyState(message: l10n.errorLoadFailed);
          }
          return NestedScrollView(
            headerSliverBuilder: (context, _) => [
              SliverToBoxAdapter(
                child: ProfileHeader(
                  profile: profile,
                  stats: statsAsync.valueOrNull,
                  isOwnProfile: isOwnProfile,
                  onEdit: () => context.push(Routes.editProfile),
                ),
              ),
              SliverPersistentHeader(
                pinned: true,
                delegate: _TabBarDelegate(
                  TabBar(
                    controller: _tabController,
                    isScrollable: true,
                    tabs: [
                      Tab(text: l10n.profilePosts),
                      Tab(text: l10n.profileAnswers),
                      if (isOwnProfile) Tab(text: l10n.profileSaved),
                      Tab(text: l10n.profileBadges),
                    ],
                  ),
                ),
              ),
            ],
            body: TabBarView(
              controller: _tabController,
              children: [
                _PostsTab(userId: userId),
                _AnswersTab(userId: userId),
                if (isOwnProfile) _SavedTab(userId: userId),
                _BadgesTab(userId: userId),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _TabBarDelegate extends SliverPersistentHeaderDelegate {
  _TabBarDelegate(this.tabBar);

  final TabBar tabBar;

  @override
  double get minExtent => tabBar.preferredSize.height;
  @override
  double get maxExtent => tabBar.preferredSize.height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return ColoredBox(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: tabBar,
    );
  }

  @override
  bool shouldRebuild(covariant _TabBarDelegate oldDelegate) => false;
}

class _PostsTab extends ConsumerWidget {
  const _PostsTab({required this.userId});
  final String userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final questionsAsync = ref.watch(questionsByAuthorProvider(userId));
    return questionsAsync.when(
      loading: () => const LoadingIndicator(),
      error: (e, _) => ErrorView(message: l10n.errorLoadFailed),
      data: (questions) {
        if (questions.isEmpty) {
          return EmptyState(message: l10n.profileNoPosts);
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: questions.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, index) => QuestionCard(
            question: questions[index],
            onTap: () => context.push(Routes.questionDetail(questions[index].id)),
          ),
        );
      },
    );
  }
}

class _AnswersTab extends ConsumerWidget {
  const _AnswersTab({required this.userId});
  final String userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final answersAsync = ref.watch(answersByAuthorProvider(userId));
    return answersAsync.when(
      loading: () => const LoadingIndicator(),
      error: (e, _) => ErrorView(message: l10n.errorLoadFailed),
      data: (answers) {
        if (answers.isEmpty) {
          return EmptyState(message: l10n.profileNoAnswers);
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: answers.length,
          separatorBuilder: (_, __) => const Divider(height: 20),
          itemBuilder: (context, index) {
            final answer = answers[index];
            return InkWell(
              onTap: () => context.push(Routes.questionDetail(answer.questionId)),
              child: Text(
                answer.body,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: context.textStyles.bodyMedium,
              ),
            );
          },
        );
      },
    );
  }
}

class _SavedTab extends ConsumerWidget {
  const _SavedTab({required this.userId});
  final String userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final savedAsync = ref.watch(savedQuestionsProvider(userId));
    return savedAsync.when(
      loading: () => const LoadingIndicator(),
      error: (e, _) => ErrorView(message: l10n.errorLoadFailed),
      data: (questions) {
        if (questions.isEmpty) {
          return EmptyState(message: l10n.profileNoSaved);
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: questions.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, index) => QuestionCard(
            question: questions[index],
            onTap: () => context.push(Routes.questionDetail(questions[index].id)),
          ),
        );
      },
    );
  }
}

class _BadgesTab extends ConsumerWidget {
  const _BadgesTab({required this.userId});
  final String userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final badgesAsync = ref.watch(userBadgesProvider(userId));
    return badgesAsync.when(
      loading: () => const LoadingIndicator(),
      error: (e, _) => ErrorView(message: l10n.errorLoadFailed),
      data: (badges) {
        if (badges.isEmpty) {
          return EmptyState(message: l10n.badgesNone, icon: Icons.emoji_events_outlined);
        }
        return BadgesGrid(badges: badges);
      },
    );
  }
}
