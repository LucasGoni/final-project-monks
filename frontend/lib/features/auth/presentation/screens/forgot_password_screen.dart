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

/// Presenta el flujo de recuperación de contraseña.
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState
    extends ConsumerState<ForgotPasswordScreen> {
  late final TextEditingController _emailController;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController();
  }

  @override
  void dispose() {
    _emailController.dispose();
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
            'Recuperar contraseña',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 16),
          const Text(
            'Te enviaremos un email para restablecer tu contraseña.',
          ),
          const SizedBox(height: 24),
          AppTextField(
            hintText: 'Correo electrónico',
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            onChanged: (String value) {},
          ),
          const SizedBox(height: 24),
          AppPrimaryButton(
            label: 'Enviar instrucciones',
            onPressed: () async {
              try {
                final email = _emailController.text.trim();

                await ref
                    .read(firebaseAuthProvider)
                    .sendPasswordResetEmail(email: email);

                if (!context.mounted) return;

                context.goNamed(
                  AppRouteNames.emailVerification,
                  queryParameters: const <String, String>{
                    'mode': 'reset',
                  },
                );
              } catch (_) {
                if (!context.mounted) return;
                showAppSnackBar(
                  context,
                  'No pudimos enviar el email de recuperación.',
                );
              }
            },
          ),
          const SizedBox(height: 16),
          Center(
            child: TextButton(
              onPressed: () =>
                  context.goNamed(AppRouteNames.login),
              child: const Text('Volver al inicio de sesión'),
            ),
          ),
        ],
      ),
    );
  }
}