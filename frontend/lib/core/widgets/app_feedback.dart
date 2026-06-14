import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:monk_doc/core/notifications/app_notifications.dart';
import 'package:monk_doc/core/router/app_route_names.dart';
import 'package:monk_doc/core/theme/app_colors.dart';
import 'package:monk_doc/core/widgets/app_buttons.dart';
import 'package:monk_doc/shared/providers/app_providers.dart';

/// Abre una confirmación de cierre de sesión reutilizable.
Future<void> showLogoutDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) {
      return Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          width: 420,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppColors.surface,
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Cerrar sesión',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 12),
              const Text('Vas a volver a la pantalla de login del MVP.'),
              const SizedBox(height: 24),
              AppPrimaryButton(
                label: 'Cerrar sesión',
                onPressed: () async {
                  try {
                    await ProviderScope.containerOf(
                      context,
                      listen: false,
                    ).read(appSessionProvider.notifier).logout();
                  } catch (error) {
                    if (!dialogContext.mounted) return;
                    showAppError(dialogContext, error);
                    return;
                  }

                  if (!context.mounted) {
                    return;
                  }
                  Navigator.of(dialogContext).pop();
                  context.goNamed(AppRouteNames.login);
                },
              ),
              const SizedBox(height: 12),
              AppSecondaryButton(
                label: 'Cancelar',
                onPressed: () => Navigator.of(dialogContext).pop(),
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// Muestra un diálogo simple de información o confirmación liviana.
Future<void> showInfoDialog({
  required BuildContext context,
  required String title,
  required String message,
  String buttonLabel = 'Entendido',
  VoidCallback? onPressed,
}) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) {
      return Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          width: 460,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppColors.surface,
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(title, style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 12),
              Text(message),
              const SizedBox(height: 24),
              AppPrimaryButton(
                label: buttonLabel,
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                  onPressed?.call();
                },
              ),
            ],
          ),
        ),
      );
    },
  );
}
