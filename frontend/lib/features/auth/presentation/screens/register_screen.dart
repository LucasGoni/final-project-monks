import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:monk_doc/core/router/app_route_names.dart';
import 'package:monk_doc/core/theme/app_colors.dart';
import 'package:monk_doc/core/widgets/app_buttons.dart';
import 'package:monk_doc/core/widgets/app_text_field.dart';
import 'package:monk_doc/features/auth/presentation/widgets/auth_shell.dart';

/// Presenta el formulario de registro.
class RegisterScreen extends StatelessWidget {
  const RegisterScreen({super.key});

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
            'Crear cuenta',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 8),
          const Text('Completá tus datos para comenzar.'),
          const SizedBox(height: 24),
          const AppTextField(hintText: 'Nombre completo'),
          const SizedBox(height: 12),
          const AppTextField(hintText: 'Correo electrónico'),
          const SizedBox(height: 12),
          const AppTextField(hintText: 'Contraseña', obscureText: true),
          const SizedBox(height: 28),
          AppPrimaryButton(
            label: 'Registrarse',
            onPressed: () => context.goNamed(AppRouteNames.emailVerification),
          ),
          const SizedBox(height: 16),
          Center(
            child: TextButton(
              onPressed: () => context.goNamed(AppRouteNames.login),
              child: const Text('¿Ya tenés cuenta? Iniciar sesión'),
            ),
          ),
        ],
      ),
    );
  }
}
