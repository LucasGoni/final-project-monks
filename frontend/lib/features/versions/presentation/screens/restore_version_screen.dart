import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:monk_doc/core/router/app_route_names.dart';
import 'package:monk_doc/core/widgets/app_buttons.dart';
import 'package:monk_doc/core/widgets/confirmation_dialog.dart';
import 'package:monk_doc/core/widgets/page_container.dart';

/// Presenta la confirmación previa a restaurar una versión.
class RestoreVersionScreen extends StatelessWidget {
  const RestoreVersionScreen({
    required this.documentId,
    required this.versionId,
    super.key,
  });

  final String documentId;
  final String versionId;

  @override
  Widget build(BuildContext context) {
    return PageContainer(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Icon(Icons.restore_outlined, size: 88),
              const SizedBox(height: 20),
              Text(
                'Restaurar versión',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 18),
              Text(
                '¿Estás seguro que deseás restaurar la versión ${versionId.toUpperCase()}?',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              const Text(
                'Se creará una nueva versión con el contenido de esa versión.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 28),
              AppPrimaryButton(
                label: 'Restaurar ${versionId.toUpperCase()}',
                onPressed: () => showConfirmationDialog(
                  context: context,
                  title: 'Versión restaurada',
                  message:
                      'El documento generará una nueva versión basada en ${versionId.toUpperCase()}.',
                  confirmLabel: 'Volver al historial',
                  onConfirm: () => context.goNamed(
                    AppRouteNames.versionsHistory,
                    pathParameters: <String, String>{'documentId': documentId},
                  ),
                ),
              ),
              const SizedBox(height: 12),
              AppSecondaryButton(
                label: 'Cancelar',
                onPressed: () => context.goNamed(
                  AppRouteNames.versionsHistory,
                  pathParameters: <String, String>{'documentId': documentId},
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
