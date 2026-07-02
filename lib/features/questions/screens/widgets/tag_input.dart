import 'package:flutter/material.dart';

import '../../../../core/widgets/tag_chip.dart';
import '../../../../l10n/gen/app_localizations.dart';

class TagInput extends StatefulWidget {
  const TagInput({super.key, required this.tags, required this.onChanged});

  final List<String> tags;
  final ValueChanged<List<String>> onChanged;

  @override
  State<TagInput> createState() => _TagInputState();
}

class _TagInputState extends State<TagInput> {
  final _controller = TextEditingController();

  void _addTag(String raw) {
    final tag = raw.trim().toLowerCase().replaceAll(' ', '-');
    if (tag.isEmpty || widget.tags.contains(tag) || widget.tags.length >= 6) {
      _controller.clear();
      return;
    }
    widget.onChanged([...widget.tags, tag]);
    _controller.clear();
  }

  void _removeTag(String tag) {
    widget.onChanged(widget.tags.where((t) => t != tag).toList());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _controller,
          decoration: InputDecoration(
            labelText: l10n.questionAddTags,
            prefixIcon: const Icon(Icons.tag_rounded),
          ),
          textInputAction: TextInputAction.done,
          onSubmitted: _addTag,
        ),
        if (widget.tags.isNotEmpty) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: widget.tags
                .map((t) => TagChip(label: t, onDeleted: () => _removeTag(t)))
                .toList(),
          ),
        ],
      ],
    );
  }
}
