import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:monk_doc/core/notifications/app_notifications.dart';
import 'package:monk_doc/core/router/app_route_names.dart';
import 'package:monk_doc/core/theme/app_colors.dart';
import 'package:monk_doc/features/auth/presentation/widgets/auth_shell.dart';
import 'package:monk_doc/shared/providers/app_providers.dart';

/// Muestra la carga inicial del producto antes de ingresar al dashboard.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  @override
  void initState() {
    super.initState();

    // ✅ Ejecutamos el bootstrap cuando el widget ya está montado
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scheduleRedirect();
    });
  }

  /// Inicializa la sesión y resuelve la redirección inicial.
Future<void> _scheduleRedirect() async {
  try {
    // Esperamos a que Firebase emita el estado de auth
    await ref
        .read(firebaseAuthProvider)
        .authStateChanges()
        .first
        .timeout(const Duration(seconds: 10));

    // Pequeño delay para UX
    await Future<void>.delayed(const Duration(milliseconds: 600));

    if (!mounted) return;

    final isAuthenticated = ref.read(
      appSessionProvider.select((state) => state.isAuthenticated),
    );

    context.goNamed(
      isAuthenticated ? AppRouteNames.dashboard : AppRouteNames.login,
    );
  } catch (_) {
    if (!mounted) return;

    showAppErrorMessage(
      context,
      'No pudimos inicializar la sesión. Continuá desde login.',
    );

    context.goNamed(AppRouteNames.login);
  }
}

  @override
  Widget build(BuildContext context) {
    return const AuthShell(
      centerContent: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          SizedBox(height: 24),
          CircleAvatar(
            radius: 34,
            backgroundColor: AppColors.surfaceAlt,
            child: Icon(
              Icons.brightness_1_outlined,
              color: AppColors.primary,
              size: 44,
            ),
          ),
          SizedBox(height: 28),
          Text(
            'MonkDoc',
            style: TextStyle(
              color: AppColors.primary,
              fontSize: 34,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 14),
          Text('Tu documentación, siempre organizada.'),
          SizedBox(height: 28),
          SizedBox(
            width: 120,
            child: LinearProgressIndicator(
              color: AppColors.primary,
              backgroundColor: AppColors.surfaceAlt,
            ),
          ),
          SizedBox(height: 14),
          Text('Cargando...'),
          SizedBox(height: 24),
        ],
      ),
    );
  }
}
