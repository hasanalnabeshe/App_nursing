import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/extensions.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_indicator.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../reports/providers/reports_providers.dart';
import '../providers/admin_providers.dart';

class AdminReportsScreen extends ConsumerWidget {
  const AdminReportsScreen({super.key});

  Future<void> _handleReport(
    BuildContext context,
    WidgetRef ref, {
    required String reportId,
    required String targetType,
    required String targetId,
    required String action,
  }) async {
    final repository = ref.read(adminRepositoryProvider);
    if (action == 'delete') {
      if (targetType == 'question') {
        await repository.deleteQuestion(targetId);
      } else if (targetType == 'answer') {
        await repository.deleteAnswer(targetId);
      }
      await ref
          .read(reportsRepositoryProvider)
          .updateReportStatus(reportId, 'action_taken');
    } else {
      await ref
          .read(reportsRepositoryProvider)
          .updateReportStatus(reportId, 'dismissed');
    }
    ref.invalidate(pendingReportsProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final reportsAsync = ref.watch(pendingReportsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.adminReports)),
      body: reportsAsync.when(
        loading: () => const LoadingIndicator(),
        error: (e, _) => ErrorView(message: l10n.errorLoadFailed),
        data: (reports) {
          if (reports.isEmpty) {
            return EmptyState(
              message: l10n.adminPendingReports,
              icon: Icons.flag_outlined,
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: reports.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final report = reports[index];
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${report.targetType} · ${report.targetId}',
                        style: context.textStyles.bodySmall,
                      ),
                      const SizedBox(height: 6),
                      Text(report.reason, style: context.textStyles.bodyMedium),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          TextButton(
                            onPressed: () => _handleReport(
                              context,
                              ref,
                              reportId: report.id,
                              targetType: report.targetType,
                              targetId: report.targetId,
                              action: 'dismiss',
                            ),
                            child: Text(l10n.actionCancel),
                          ),
                          const SizedBox(width: 8),
                          FilledButton.tonal(
                            onPressed: () => _handleReport(
                              context,
                              ref,
                              reportId: report.id,
                              targetType: report.targetType,
                              targetId: report.targetId,
                              action: 'delete',
                            ),
                            child: Text(l10n.adminDeletePost),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
