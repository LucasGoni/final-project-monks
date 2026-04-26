import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:monk_doc/core/router/app_route_names.dart';
import 'package:monk_doc/core/theme/app_colors.dart';
import 'package:monk_doc/core/widgets/app_buttons.dart';
import 'package:monk_doc/core/widgets/app_feedback.dart';
import 'package:monk_doc/core/widgets/app_text_field.dart';
import 'package:monk_doc/features/auth/presentation/widgets/auth_shell.dart';
import 'package:monk_doc/shared/providers/app_providers.dart';

/// Presenta el formulario de inicio de sesión.
class LoginScreen extends ConsumerWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AuthShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Text(
            'MonkDoc',
            style: TextStyle(
              color: AppColors.primary,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 28),
          Text(
            'Bienvenido de nuevo',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 8),
          const Text('Iniciá sesión para continuar'),
          const SizedBox(height: 24),
          AppSecondaryButton(
            label: 'Continuar con Google',
            onPressed: () {
              ref.read(appSessionProvider.notifier).login();
              showAppSnackBar(
                context,
                'Login con Google simulado. Entrando al dashboard.',
              );
              context.goNamed(AppRouteNames.dashboard);
            },
          ),
          const SizedBox(height: 12),
          AppSecondaryButton(
            label: 'Continuar con Email',
            onPressed: () => showAppSnackBar(
              context,
              'Completá email y contraseña para el flujo mock.',
            ),
          ),
          const SizedBox(height: 20),
          const AppTextField(hintText: 'Correo electrónico'),
          const SizedBox(height: 12),
          const AppTextField(hintText: 'Contraseña', obscureText: true),
          const SizedBox(height: 12),
          TextButton(
            onPressed: () => context.goNamed(AppRouteNames.forgotPassword),
            child: const Text('¿Olvidaste tu contraseña?'),
          ),
          const SizedBox(height: 8),
          AppPrimaryButton(
            label: 'Iniciar sesión',
            onPressed: () {
              ref.read(appSessionProvider.notifier).login();
              context.goNamed(AppRouteNames.dashboard);
            },
          ),
          const SizedBox(height: 14),
          Center(
            child: TextButton(
              onPressed: () => context.goNamed(AppRouteNames.register),
              child: const Text('¿No tenés cuenta? Registrate'),
            ),
          ),
        ],
      ),
    );
  }
}
