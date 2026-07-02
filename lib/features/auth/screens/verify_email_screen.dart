import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers/supabase_provider.dart';
import '../../../core/router/route_names.dart';
import '../../../core/utils/extensions.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../providers/auth_provider.dart';

class VerifyEmailScreen extends ConsumerWidget {
  const VerifyEmailScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final authState = ref.watch(authControllerProvider);
    final email = ref.watch(currentSupabaseUserProvider)?.email;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.mark_email_unread_outlined,
                  size: 64,
                  color: context.colors.primary,
                ),
                const SizedBox(height: 20),
                Text(
                  l10n.authVerifyEmailTitle,
                  style: context.textStyles.headlineSmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),
                Text(
                  l10n.authVerifyEmailDesc,
                  style: context.textStyles.bodyMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 28),
                PrimaryButton(
                  label: l10n.authResendEmail,
                  outlined: true,
                  isLoading: authState.isLoading,
                  onPressed: email == null
                      ? null
                      : () => ref
                            .read(authControllerProvider.notifier)
                            .resendVerificationEmail(email),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () async {
                    await ref.read(authControllerProvider.notifier).signOut();
                    if (context.mounted) context.go(Routes.login);
                  },
                  child: Text(l10n.authSignOut),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
