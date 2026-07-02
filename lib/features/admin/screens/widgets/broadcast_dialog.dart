import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/extensions.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../providers/admin_providers.dart';

Future<void> showBroadcastDialog(BuildContext context, WidgetRef ref) {
  final l10n = AppLocalizations.of(context);
  final titleController = TextEditingController();
  final bodyController = TextEditingController();

  return showDialog(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(l10n.adminBroadcast),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: titleController,
            decoration: const InputDecoration(labelText: 'Title'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: bodyController,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'Message'),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: Text(l10n.actionCancel),
        ),
        FilledButton(
          onPressed: () async {
            final title = titleController.text.trim();
            final body = bodyController.text.trim();
            if (title.isEmpty || body.isEmpty) return;
            await ref
                .read(adminActionsControllerProvider.notifier)
                .broadcast(title: title, body: body);
            if (dialogContext.mounted) Navigator.of(dialogContext).pop();
            if (context.mounted) context.showSnackBar(l10n.actionDone);
          },
          child: Text(l10n.actionSend),
        ),
      ],
    ),
  );
}
