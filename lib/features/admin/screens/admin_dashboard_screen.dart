import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/route_names.dart';
import '../../../core/utils/extensions.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_indicator.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../providers/admin_providers.dart';
import 'widgets/broadcast_dialog.dart';

class AdminDashboardScreen extends ConsumerWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final statsAsync = ref.watch(adminStatsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.adminTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          statsAsync.when(
            loading: () => const LoadingIndicator(),
            error: (e, _) => ErrorView(message: l10n.errorLoadFailed),
            data: (stats) => GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.6,
              children: [
                _StatCard(label: l10n.adminTotalUsers, value: stats.totalUsers),
                _StatCard(
                  label: l10n.adminTotalQuestions,
                  value: stats.totalQuestions,
                ),
                _StatCard(
                  label: l10n.adminTotalAnswers,
                  value: stats.totalAnswers,
                ),
                _StatCard(
                  label: l10n.adminPendingReports,
                  value: stats.pendingReports,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.people_outline_rounded),
                  title: Text(l10n.adminUsers),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push(Routes.adminUsers),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.flag_outlined),
                  title: Text(l10n.adminReports),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push(Routes.adminReports),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.category_outlined),
                  title: Text(l10n.adminCategories),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push(Routes.adminCategories),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.campaign_outlined),
                  title: Text(l10n.adminBroadcast),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => showBroadcastDialog(context, ref),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '$value',
              style: context.textStyles.headlineSmall?.copyWith(
                color: context.colors.primary,
              ),
            ),
            const SizedBox(height: 4),
            Text(label, style: context.textStyles.bodySmall),
          ],
        ),
      ),
    );
  }
}
