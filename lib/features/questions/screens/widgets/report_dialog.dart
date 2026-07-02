import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/extensions.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../../reports/providers/reports_providers.dart';

Future<void> showReportDialog(
  BuildContext context,
  WidgetRef ref, {
  required String targetType,
  required String targetId,
}) {
  final controller = TextEditingController();
  final l10n = AppLocalizations.of(context);

  return showDialog(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(l10n.reportDialogTitle),
      content: TextField(
        controller: controller,
        maxLines: 3,
        decoration: InputDecoration(hintText: l10n.reportReasonHint),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: Text(l10n.actionCancel),
        ),
        FilledButton(
          onPressed: () async {
            final reporterId = ref.read(currentSupabaseUserProvider)?.id;
            final reason = controller.text.trim();
            if (reporterId == null || reason.isEmpty) return;
            await ref
                .read(reportsRepositoryProvider)
                .createReport(
                  reporterId: reporterId,
                  targetType: targetType,
                  targetId: targetId,
                  reason: reason,
                );
            if (dialogContext.mounted) Navigator.of(dialogContext).pop();
            if (context.mounted) {
              context.showSnackBar(l10n.actionDone);
            }
          },
          child: Text(l10n.actionReport),
        ),
      ],
    ),
  );
}
