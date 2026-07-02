import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/extensions.dart';

class VoteButtons extends StatelessWidget {
  const VoteButtons({
    super.key,
    required this.votesCount,
    required this.myVote,
    required this.onVote,
    this.axis = Axis.vertical,
  });

  final int votesCount;
  final int? myVote;
  final ValueChanged<int> onVote;
  final Axis axis;

  @override
  Widget build(BuildContext context) {
    final upSelected = myVote == 1;
    final downSelected = myVote == -1;

    final children = [
      InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => onVote(upSelected ? 0 : 1),
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Icon(
            Icons.arrow_upward_rounded,
            color: upSelected ? AppColors.upvote : context.colors.outline,
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        child: Text(
          '$votesCount',
          style: context.textStyles.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => onVote(downSelected ? 0 : -1),
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Icon(
            Icons.arrow_downward_rounded,
            color: downSelected ? AppColors.downvote : context.colors.outline,
          ),
        ),
      ),
    ];

    return axis == Axis.vertical
        ? Column(mainAxisSize: MainAxisSize.min, children: children)
        : Row(mainAxisSize: MainAxisSize.min, children: children);
  }
}
