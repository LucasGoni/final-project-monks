import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:monk_doc/core/router/app_route_names.dart';
import 'package:monk_doc/core/theme/app_colors.dart';
import 'package:monk_doc/core/widgets/app_buttons.dart';
import 'package:monk_doc/features/auth/presentation/widgets/auth_shell.dart';

/// Confirma el envío de un correo para verificación o recuperación.
class EmailVerificationScreen extends StatelessWidget {
  const EmailVerificationScreen({super.key});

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
            'Revisá tu correo',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 16),
          const Text(
            'Te enviamos un enlace para verificar tu cuenta.\nRevisá tu bandeja de entrada.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 32),
          AppPrimaryButton(
            label: 'Ir al inicio de sesión',
            onPressed: () => context.goNamed(AppRouteNames.login),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
