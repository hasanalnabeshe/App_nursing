import 'package:flutter/material.dart';

import '../../../../core/models/badge.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/extensions.dart';

const Map<String, IconData> _badgeIcons = {
  'star': Icons.star_rounded,
  'trending_up': Icons.trending_up_rounded,
  'verified': Icons.verified_rounded,
  'workspace_premium': Icons.workspace_premium_rounded,
  'military_tech': Icons.military_tech_rounded,
  'badge': Icons.emoji_events_rounded,
};

class BadgesGrid extends StatelessWidget {
  const BadgesGrid({super.key, required this.badges});

  final List<AppBadge> badges;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.9,
      ),
      itemCount: badges.length,
      itemBuilder: (context, index) {
        final badge = badges[index];
        return Column(
          children: [
            CircleAvatar(
              radius: 30,
              backgroundColor: AppColors.gold.withValues(alpha: 0.15),
              child: Icon(
                _badgeIcons[badge.iconKey] ?? Icons.emoji_events_rounded,
                color: AppColors.gold,
                size: 28,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              badge.key.replaceAll('_', ' '),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: context.textStyles.bodySmall,
            ),
          ],
        );
      },
    );
  }
}
