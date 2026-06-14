import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:monk_doc/core/notifications/app_notifications.dart';
import 'package:monk_doc/core/router/app_route_names.dart';
import 'package:monk_doc/core/widgets/app_feedback.dart';
import 'package:monk_doc/features/documents/data/application/documents_controller.dart';
import 'package:monk_doc/features/review/data/services/review_mutation_service.dart';
import 'package:monk_doc/shared/errors/review_already_pending_exception.dart';
import 'package:monk_doc/shared/models/document_detail.dart';
import 'package:monk_doc/features/documents/presentation/screens/document_detail/widgets/editor_toolbar.dart';

/// ✅ SEND TO REVIEW
Future<void> onSendToReview(
  BuildContext context,
  WidgetRef ref,
  DocumentDetail document,
) async {
  try {
    await ref
        .read(reviewMutationServiceProvider)
        .sendDocumentToReview(document.id);

    if (!context.mounted) return;

    showAppSuccess(context, 'Documento enviado a revisión.');

    context.goNamed(AppRouteNames.reviewRequests);
  } catch (error) {
    if (!context.mounted) return;

    if (error is ReviewAlreadyPendingException) {
      await showInfoDialog(
        context: context,
        title: 'Revisión pendiente',
        message:
            'Este documento ya fue enviado a revisión y todavía está pendiente.',
      );
    } else {
      final rawMessage = error.toString();

      final message = rawMessage.startsWith('Exception: ')
          ? rawMessage.substring('Exception: '.length)
          : 'No se pudo enviar el documento a revisión.';

      await showInfoDialog(
        context: context,
        title: 'No pudimos enviar el documento',
        message: message,
      );
    }
  }
}

/// ✅ UNLOCK DOCUMENT
Future<void> onUnlockPressed(
  BuildContext context,
  WidgetRef ref,
  DocumentDetail document,
) async {
  try {
    await ref.read(documentsControllerProvider).unlock(document.id);

    if (!context.mounted) return;

    showAppSuccess(context, 'Documento desbloqueado.');
  } catch (e) {
    if (!context.mounted) return;
    showAppError(context, e);
  }
}

/// ✅ CONFIRM DELETE
Future<void> confirmDelete(
  BuildContext context,
  WidgetRef ref,
  DocumentDetail document,
) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        title: const Text('Eliminar documento'),
        content:
            const Text('¿Estás seguro? Esta acción no se puede deshacer.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Eliminar'),
          ),
        ],
      );
    },
  );

  if (confirmed != true) return;
  if (!context.mounted) return;

  await onDeletePressed(context, ref, document.id);
}

/// ✅ DELETE DOCUMENT
Future<void> onDeletePressed(
  BuildContext context,
  WidgetRef ref,
  String documentId,
) async {
  try {
    await ref.read(documentsControllerProvider).delete(documentId);

    if (!context.mounted) return;

    showAppSuccess(context, 'Documento eliminado correctamente');

    context.goNamed(AppRouteNames.documentsExplorer);
  } catch (e) {
    if (!context.mounted) return;
    showAppError(context, e);
  }
}