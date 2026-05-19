import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';

import 'package:monk_doc/core/router/app_route_names.dart';
import 'package:monk_doc/core/theme/app_colors.dart';
import 'package:monk_doc/core/widgets/app_buttons.dart';
import 'package:monk_doc/core/widgets/app_feedback.dart';
import 'package:monk_doc/core/widgets/app_text_field.dart';
import 'package:monk_doc/features/auth/presentation/widgets/auth_shell.dart';
import 'package:monk_doc/shared/enums/ui_state_variant.dart';
import 'package:monk_doc/shared/providers/app_providers.dart';

/// Pantalla de inicio de sesión.
/// ✅ Google Sign-In (Firebase Auth real)
/// ✅ Email + contraseña (Firebase Auth real — signInWithEmailAndPassword)
/// ❗ NO navega manualmente
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({
    required this.variant,
    super.key,
  });

  final UiStateVariant variant;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  late final TextEditingController _emailController;
  late final TextEditingController _passwordController;

  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController();
    _passwordController = TextEditingController(); // UI only
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Google Sign-In (NO se toca)
  // ---------------------------------------------------------------------------
  Future<void> _signInWithGoogle() async {
    if (!kIsWeb) return;

    final auth = ref.read(firebaseAuthProvider);
    final provider = GoogleAuthProvider();

    provider.setCustomParameters({
      'prompt': 'select_account',
    });

    await auth.signInWithPopup(provider);
  }

  // ---------------------------------------------------------------------------
  // Email + password login (Firebase Auth real)
  // ---------------------------------------------------------------------------
  Future<void> _signInWithEmail() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      throw Exception('Email y contraseña requeridos');
    }

    await ref
        .read(firebaseAuthProvider)
        .signInWithEmailAndPassword(email: email, password: password);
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
            'Bienvenido',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 8),
          const Text('Ingresá con tu email o Google'),

          const SizedBox(height: 24),

          // ------------------------------------------------------------------
          // Google Sign-In (web)
          // ------------------------------------------------------------------
          if (kIsWeb) ...[
            AppSecondaryButton(
              label:
                  _loading ? 'Iniciando sesión...' : 'Continuar con Google',
              onPressed: _loading
                  ? null
                  : () async {
                      try {
                        setState(() => _loading = true);
                        await _signInWithGoogle();
                      } catch (_) {
                        if (!mounted) return;
                        showAppSnackBar(
                          context,
                          'No pudimos iniciar sesión con Google.',
                        );
                      } finally {
                        if (mounted) {
                          setState(() => _loading = false);
                        }
                      }
                    },
            ),
            const SizedBox(height: 20),
          ],

          // ------------------------------------------------------------------
          // Email
          // ------------------------------------------------------------------
          AppTextField(
            hintText: 'Correo electrónico',
            controller: _emailController,
            onChanged: (_) {},
          ),
          const SizedBox(height: 12),

          // ------------------------------------------------------------------
          // Contraseña (solo UI, NO se valida)
          // ------------------------------------------------------------------
          AppTextField(
            hintText: 'Contraseña',
            controller: _passwordController,
            obscureText: true,
            onChanged: (_) {}, // no hace nada
          ),

          const SizedBox(height: 20),

          AppPrimaryButton(
            label: _loading ? 'Ingresando...' : 'Iniciar sesión',
            onPressed: _loading
                ? null
                : () async {
                    try {
                      setState(() => _loading = true);
                      await _signInWithEmail();
                    } catch (_) {
                      if (!mounted) return;
                      showAppSnackBar(
                        context,
                        'Email o contraseña incorrectos.',
                      );
                    } finally {
                      if (mounted) {
                        setState(() => _loading = false);
                      }
                    }
                  },
          ),

          const SizedBox(height: 14),

          Center(
            child: TextButton(
              onPressed: () =>
                  context.goNamed(AppRouteNames.register),
              child: const Text('¿No tenés cuenta? Registrate'),
            ),
          ),
        ],
      ),
    );
  }
}