import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/route_names.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/extensions.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_indicator.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../profile/providers/profile_providers.dart';

class LeaderboardScreen extends ConsumerWidget {
  const LeaderboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final leaderboardAsync = ref.watch(leaderboardProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.leaderboardTitle)),
      body: leaderboardAsync.when(
        loading: () => const LoadingIndicator(),
        error: (e, _) => ErrorView(message: l10n.errorLoadFailed),
        data: (members) => ListView.separated(
          padding: const EdgeInsets.symmetric(vertical: 8),
          itemCount: members.length,
          separatorBuilder: (_, __) => const Divider(height: 1),
          itemBuilder: (context, index) {
            final member = members[index];
            final rankColor = switch (index) {
              0 => AppColors.gold,
              1 => AppColors.silver,
              2 => AppColors.bronze,
              _ => null,
            };
            return ListTile(
              onTap: () => context.push(Routes.userProfile(member.id)),
              leading: SizedBox(
                width: 56,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 24,
                      child: Text(
                        '${index + 1}',
                        style: context.textStyles.titleMedium?.copyWith(
                          color: rankColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    UserAvatar(
                      avatarUrl: member.avatarUrl,
                      displayName: member.displayName,
                      radius: 18,
                    ),
                  ],
                ),
              ),
              title: Text(member.displayName),
              subtitle: Text(l10n.pointsLevel(member.level)),
              trailing: Text(
                '${member.points}',
                style: context.textStyles.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: context.colors.primary,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
