import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:monk_doc/core/router/app_route_names.dart';
import 'package:monk_doc/core/theme/app_colors.dart';
import 'package:monk_doc/core/widgets/app_buttons.dart';
import 'package:monk_doc/core/widgets/app_feedback.dart';
import 'package:monk_doc/core/widgets/app_text_field.dart';
import 'package:monk_doc/features/auth/presentation/widgets/auth_shell.dart';
import 'package:monk_doc/shared/providers/firebase_providers.dart';

/// Presenta el formulario de registro.
class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _passwordController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _emailController = TextEditingController();
    _passwordController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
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
            'Crear cuenta',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 8),
          const Text('Completá tus datos para comenzar.'),
          const SizedBox(height: 24),

          AppTextField(
            hintText: 'Nombre completo',
            controller: _nameController,
            onChanged: (_) {},
          ),
          const SizedBox(height: 12),

          AppTextField(
            hintText: 'Correo electrónico',
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            onChanged: (_) {},
          ),
          const SizedBox(height: 12),

          AppTextField(
            hintText: 'Contraseña',
            controller: _passwordController,
            obscureText: true,
            onChanged: (_) {},
          ),
          const SizedBox(height: 28),

          AppPrimaryButton(
            label: 'Registrarse',
            onPressed: () async {
              try {
                final auth = ref.read(firebaseAuthProvider);

                final credential =
                    await auth.createUserWithEmailAndPassword(
                  email: _emailController.text.trim(),
                  password: _passwordController.text,
                );

                // Guardamos el nombre del usuario
                await credential.user?.updateDisplayName(
                  _nameController.text.trim(),
                );

                // Enviar email de verificación (opcional pero recomendado)
                await credential.user?.sendEmailVerification();

                if (!context.mounted) return;

                context.goNamed(
                  AppRouteNames.emailVerification,
                  queryParameters: const <String, String>{
                    'mode': 'registered',
                  },
                );
              } catch (_) {
                if (!context.mounted) return;
                showAppSnackBar(
                  context,
                  'No pudimos crear la cuenta. Revisá los datos.',
                );
              }
            },
          ),

          const SizedBox(height: 16),

          Center(
            child: TextButton(
              onPressed: () =>
                  context.goNamed(AppRouteNames.login),
              child: const Text('¿Ya tenés cuenta? Iniciar sesión'),
            ),
          ),
        ],
      ),
    );
  }
}
