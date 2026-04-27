import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:monk_doc/core/router/app_route_names.dart';
import 'package:monk_doc/core/theme/app_colors.dart';
import 'package:monk_doc/core/widgets/app_buttons.dart';
import 'package:monk_doc/features/auth/presentation/widgets/auth_shell.dart';

/// Confirma un resultado positivo de auth como registro o recuperación.
class EmailVerificationScreen extends StatelessWidget {
  const EmailVerificationScreen({
    required this.title,
    required this.message,
    this.buttonLabel = 'Ir al inicio de sesión',
    super.key,
  });

  final String title;
  final String message;
  final String buttonLabel;

  @override
  Widget build(BuildContext context) {
    return AuthShell(
      centerContent: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const SizedBox(height: 16),
          const CircleAvatar(
            radius: 48,
            backgroundColor: AppColors.surfaceAlt,
            child: Icon(
              Icons.mark_email_read_outlined,
              color: AppColors.primary,
              size: 52,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            title,
            style: Theme.of(context).textTheme.headlineMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          Text(
            message,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 32),
          AppPrimaryButton(
            label: buttonLabel,
            onPressed: () => context.goNamed(AppRouteNames.login),
          ),
          const SizedBox(height: 14),
          TextButton(
            onPressed: () => context.goNamed(AppRouteNames.login),
            child: const Text('Cliqueá aquí para hacer log in'),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
