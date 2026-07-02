import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/extensions.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../providers/questions_providers.dart';
import 'comment_tile.dart';

class CommentsSection extends ConsumerStatefulWidget {
  const CommentsSection({
    super.key,
    required this.targetType,
    required this.targetId,
  });

  final String targetType;
  final String targetId;

  @override
  ConsumerState<CommentsSection> createState() => _CommentsSectionState();
}

class _CommentsSectionState extends ConsumerState<CommentsSection> {
  final _controller = TextEditingController();
  bool _isSending = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final text = _controller.text.trim();
    final userId = ref.read(currentSupabaseUserProvider)?.id;
    if (text.isEmpty || userId == null) return;
    setState(() => _isSending = true);
    try {
      await ref
          .read(questionsRepositoryProvider)
          .createComment(
            authorId: userId,
            targetType: widget.targetType,
            targetId: widget.targetId,
            body: text,
          );
      _controller.clear();
      ref.invalidate(commentsProvider((widget.targetType, widget.targetId)));
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final commentsAsync = ref.watch(
      commentsProvider((widget.targetType, widget.targetId)),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        commentsAsync.when(
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: LinearProgressIndicator(),
          ),
          error: (e, _) => const SizedBox.shrink(),
          data: (comments) => Column(
            children: comments.map((c) => CommentTile(comment: c)).toList(),
          ),
        ),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                decoration: InputDecoration(
                  hintText: l10n.commentHint,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                ),
                onSubmitted: (_) => _submit(),
              ),
            ),
            IconButton(
              icon: _isSending
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(Icons.send_rounded, color: context.colors.primary),
              onPressed: _isSending ? null : _submit,
            ),
          ],
        ),
      ],
    );
  }
}
