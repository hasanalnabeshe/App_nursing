import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/route_names.dart';
import '../../../core/utils/extensions.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_indicator.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../providers/admin_providers.dart';

class AdminUsersScreen extends ConsumerStatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  ConsumerState<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends ConsumerState<AdminUsersScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final usersAsync = ref.watch(adminUserSearchProvider(_query));

    return Scaffold(
      appBar: AppBar(
        title: TextField(
          decoration: InputDecoration(
            hintText: l10n.messagesSearchUsers,
            border: InputBorder.none,
          ),
          onChanged: (v) => setState(() => _query = v),
        ),
      ),
      body: usersAsync.when(
        loading: () => const LoadingIndicator(),
        error: (e, _) => ErrorView(message: l10n.errorLoadFailed),
        data: (users) => ListView.separated(
          itemCount: users.length,
          separatorBuilder: (_, __) => const Divider(height: 1),
          itemBuilder: (context, index) {
            final user = users[index];
            return ListTile(
              onTap: () => context.push(Routes.userProfile(user.id)),
              leading: UserAvatar(
                avatarUrl: user.avatarUrl,
                displayName: user.displayName,
              ),
              title: Text(user.displayName),
              subtitle: Text(user.role.name),
              trailing: TextButton(
                onPressed: () async {
                  await ref
                      .read(adminActionsControllerProvider.notifier)
                      .toggleBan(
                        user.id,
                        !user.isBanned,
                        reason: user.isBanned ? null : 'Violation of community guidelines',
                      );
                  ref.invalidate(adminUserSearchProvider(_query));
                },
                child: Text(
                  user.isBanned ? l10n.adminUnbanUser : l10n.adminBanUser,
                  style: TextStyle(
                    color: user.isBanned ? context.colors.primary : context.colors.error,
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
