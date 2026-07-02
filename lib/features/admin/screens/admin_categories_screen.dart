import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_icons.dart';
import '../../../core/utils/category_localizer.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_indicator.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../providers/admin_providers.dart';

class AdminCategoriesScreen extends ConsumerWidget {
  const AdminCategoriesScreen({super.key});

  Future<void> _showAddDialog(BuildContext context, WidgetRef ref) async {
    final slugController = TextEditingController();
    await showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('New category'),
        content: TextField(
          controller: slugController,
          decoration: const InputDecoration(
            labelText: 'slug (e.g. mental_health)',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final slug = slugController.text.trim();
              if (slug.isEmpty) return;
              await ref
                  .read(adminActionsControllerProvider.notifier)
                  .createCategory(slug: slug, iconKey: 'general', sortOrder: 99);
              if (dialogContext.mounted) Navigator.of(dialogContext).pop();
              ref.invalidate(adminCategoriesProvider);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final categoriesAsync = ref.watch(adminCategoriesProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.adminCategories),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_rounded),
            onPressed: () => _showAddDialog(context, ref),
          ),
        ],
      ),
      body: categoriesAsync.when(
        loading: () => const LoadingIndicator(),
        error: (e, _) => ErrorView(message: l10n.errorLoadFailed),
        data: (categories) => ListView.separated(
          itemCount: categories.length,
          separatorBuilder: (_, __) => const Divider(height: 1),
          itemBuilder: (context, index) {
            final category = categories[index];
            return ListTile(
              leading: Icon(AppIcons.forKey(category.iconKey)),
              title: Text(localizedCategoryName(l10n, category.slug)),
              subtitle: Text(category.slug),
              trailing: IconButton(
                icon: const Icon(Icons.delete_outline_rounded),
                onPressed: () async {
                  await ref
                      .read(adminActionsControllerProvider.notifier)
                      .deleteCategory(category.id);
                  ref.invalidate(adminCategoriesProvider);
                },
              ),
            );
          },
        ),
      ),
    );
  }
}
