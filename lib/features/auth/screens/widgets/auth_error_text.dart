import 'package:flutter/material.dart';

import '../../../../core/utils/extensions.dart';

class AuthErrorText extends StatelessWidget {
  const AuthErrorText({super.key, this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    if (message == null || message!.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Text(
        message!,
        style: context.textStyles.bodySmall?.copyWith(
          color: context.colors.error,
        ),
      ),
    );
  }
}
