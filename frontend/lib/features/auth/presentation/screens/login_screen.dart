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
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  late final TextEditingController _emailController;
  late final TextEditingController _passwordController;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController();
    _passwordController = TextEditingController();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
            onPressed: () async {
              final error = await ref
                  .read(appSessionProvider.notifier)
                  .loginWithGoogle();
              if (!context.mounted) return;
              if (error != null) {
                showAppSnackBar(context, error);
                return;
              }
              context.goNamed(AppRouteNames.dashboard);
            },
          ),
          const SizedBox(height: 12),
          AppSecondaryButton(
            label: 'Continuar con Email',
            onPressed: () => showAppSnackBar(
              context,
              'Completá email y contraseña para iniciar sesión.',
            ),
          ),
          const SizedBox(height: 20),
          AppTextField(
            hintText: 'Correo electrónico',
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
          ),
          const SizedBox(height: 12),
          AppTextField(
            hintText: 'Contraseña',
            controller: _passwordController,
            obscureText: true,
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: () => context.goNamed(AppRouteNames.forgotPassword),
            child: const Text('¿Olvidaste tu contraseña?'),
          ),
          const SizedBox(height: 8),
          AppPrimaryButton(
            label: 'Iniciar sesión',
            onPressed: () async {
              final error = await ref
                  .read(appSessionProvider.notifier)
                  .loginWithEmail(
                    email: _emailController.text.trim(),
                    password: _passwordController.text,
                  );
              if (!context.mounted) return;
              if (error != null) {
                showAppSnackBar(context, error);
                return;
              }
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
