import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/models/profile.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/utils/extensions.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/user_avatar.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../messages/providers/chat_providers.dart';
import '../../data/profile_repository.dart';
import '../../providers/profile_providers.dart';

class ProfileHeader extends ConsumerWidget {
  const ProfileHeader({
    super.key,
    required this.profile,
    required this.stats,
    required this.isOwnProfile,
    required this.onEdit,
  });

  final Profile profile;
  final ProfileStats? stats;
  final bool isOwnProfile;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final isFollowingAsync = ref.watch(isFollowingProvider(profile.id));

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          UserAvatar(
            avatarUrl: profile.avatarUrl,
            displayName: profile.displayName,
            radius: 44,
          ),
          const SizedBox(height: 12),
          Text(profile.displayName, style: context.textStyles.headlineSmall),
          if (profile.university != null || profile.country != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                [
                  profile.university,
                  profile.country,
                ].where((e) => e != null && e.isNotEmpty).join(' · '),
                style: context.textStyles.bodyMedium,
              ),
            ),
          if (profile.bio != null && profile.bio!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                profile.bio!,
                textAlign: TextAlign.center,
                style: context.textStyles.bodyMedium,
              ),
            ),
          const SizedBox(height: 16),
          _StatsRow(profile: profile, stats: stats, l10n: l10n),
          const SizedBox(height: 16),
          if (isOwnProfile)
            PrimaryButton(
              label: l10n.profileEdit,
              outlined: true,
              onPressed: onEdit,
            )
          else
            Row(
              children: [
                Expanded(
                  child: isFollowingAsync.when(
                    loading: () => const PrimaryButton(
                      label: '',
                      onPressed: null,
                      isLoading: true,
                    ),
                    error: (_, __) => const SizedBox.shrink(),
                    data: (isFollowing) => PrimaryButton(
                      label: isFollowing
                          ? l10n.profileUnfollow
                          : l10n.profileFollow,
                      outlined: isFollowing,
                      onPressed: () => ref
                          .read(followControllerProvider.notifier)
                          .toggleFollow(profile.id, isFollowing),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: PrimaryButton(
                    label: l10n.profileMessage,
                    outlined: true,
                    onPressed: () async {
                      final conversationId = await ref
                          .read(chatControllerProvider.notifier)
                          .openDirectConversation(profile.id);
                      if (context.mounted) {
                        context.push(Routes.chat(conversationId));
                      }
                    },
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _StatsRow extends StatelessWidget {
  const _StatsRow({required this.profile, required this.stats, required this.l10n});

  final Profile profile;
  final ProfileStats? stats;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    Widget stat(String value, String label) => Column(
      children: [
        Text(
          value,
          style: context.textStyles.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        Text(label, style: context.textStyles.bodySmall),
      ],
    );

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        stat('${profile.points}', l10n.profilePoints),
        stat(l10n.pointsLevel(profile.level), ''),
        stat('${stats?.questionsCount ?? 0}', l10n.profilePosts),
        stat('${stats?.answersCount ?? 0}', l10n.profileAnswers),
        stat('${stats?.followersCount ?? 0}', l10n.profileFollowers),
        stat('${stats?.followingCount ?? 0}', l10n.profileFollowing),
      ],
    );
  }
}
