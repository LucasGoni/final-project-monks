import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:monk_doc/core/router/app_route_names.dart';
import 'package:monk_doc/core/widgets/app_buttons.dart';
import 'package:monk_doc/core/widgets/app_feedback.dart';
import 'package:monk_doc/core/widgets/async_state_widgets.dart';
import 'package:monk_doc/core/widgets/breadcrumbs.dart';
import 'package:monk_doc/core/widgets/page_container.dart';
import 'package:monk_doc/features/documents/presentation/widgets/document_markdown_card.dart';
import 'package:monk_doc/features/documents/presentation/widgets/document_metadata_card.dart';
import 'package:monk_doc/shared/enums/ui_state_variant.dart';
import 'package:monk_doc/shared/models/app_user.dart';
import 'package:monk_doc/shared/models/document_detail.dart';
import 'package:monk_doc/shared/models/user_role.dart';
import 'package:monk_doc/shared/providers/app_providers.dart';

class DocumentDetailScreen extends ConsumerWidget {
  const DocumentDetailScreen({
    required this.documentId,
    required this.variant,
    super.key,
  });

  final String documentId;
  final UiStateVariant variant;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final document = ref.watch(
      firestoreDocumentDetailStreamProvider(documentId),
    );

    return PageContainer(
      child: document.when(
        data: (doc) {
          if (doc.isLockExpired) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              ref.read(lockServiceProvider).releaseLockIfExpired(doc);
            });
          }

          return _DocumentView(document: doc);
        },

        error: (_, _) =>
            const ErrorStateView(message: 'No pudimos cargar el documento.'),
        loading: () => const LoadingStateView(),
      ),
    );
  }
}

class _DocumentView extends ConsumerWidget {
  const _DocumentView({required this.document});

  final DocumentDetail document;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentUser = ref.read(appSessionProvider).currentUser;

    final canEdit = _canEditDocument(currentUser, document);

    final canEditNow =
        canEdit &&
        (!document.isLockedValid || document.lockedByUserId == currentUser.id);

    // 🔓 Permisos para desbloquear
    final isOwner = document.lockedByUserId == currentUser.id;

    final isAdmin = currentUser.role.toLowerCase() == 'admin';

    final canUnlock = document.isLockedValid && (isOwner || isAdmin);

    final hasUnpublishedChanges =
        document.publishedMarkdownContent.trim().isNotEmpty &&
        document.markdownContent.trim() !=
            document.publishedMarkdownContent.trim();

    return ListView(
      children: [
        Breadcrumbs(text: '${document.category} / ${document.title}'),
        const SizedBox(height: 16),

        Text(
          document.title,
          style: Theme.of(
            context,
          ).textTheme.displaySmall?.copyWith(fontSize: 28),
        ),

        // 🔒 Indicador de bloqueo
        if (document.isLockedValid && document.lockedByUserId != currentUser.id)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Row(
              children: [
                const Icon(Icons.lock, color: Colors.orange),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Documento en edición por '
                    '${document.lockedByFullName ?? 'otro usuario'}',
                    style: const TextStyle(
                      color: Colors.orange,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        // 🚨 Banner visible de documento bloqueado
        if (document.isLockedValid)
          Padding(
            padding: const EdgeInsets.only(top: 16, bottom: 8),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.12),
                border: Border.all(color: Colors.red),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                children: [
                  const Icon(Icons.lock, color: Colors.red),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Documento bloqueado. Edición en curso...',
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: Colors.red,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 20),

        DocumentMetadataCard(document: document),
        if (hasUnpublishedChanges) ...[
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: Colors.orange.withOpacity(0.12),
              border: Border.all(color: Colors.orange),
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Row(
              children: [
                Icon(Icons.warning_amber_rounded, color: Colors.orange),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Este documento tiene cambios sin publicar. Enviá el documento a revisión para que puedan aprobarlos.',
                    style: TextStyle(
                      color: Colors.orange,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],

        const SizedBox(height: 20),

        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ⬅️ Grupo izquierdo
            SizedBox(
              width: 150,
              child: AppPrimaryButton(
                label: 'Editar',
                onPressed: canEditNow
                    ? () async {
                        try {
                          await ref
                              .read(appSessionProvider.notifier)
                              .lockDocument(
                                documentId: document.id,
                                userId: currentUser.id,
                                fullName: currentUser.fullName,
                              );

                          if (!context.mounted) return;

                          context.goNamed(
                            AppRouteNames.documentEditor,
                            pathParameters: {'documentId': document.id},
                          );
                        } catch (_) {
                          if (!context.mounted) return;

                          showAppSnackBar(
                            context,
                            'El documento está siendo editado por otro usuario',
                          );
                        }
                      }
                    : null,
              ),
            ),

            const SizedBox(width: 12),

            SizedBox(
              width: 180,
              child: AppSecondaryButton(
                label: 'Historial',
                onPressed: () => context.goNamed(
                  AppRouteNames.versionsHistory,
                  pathParameters: {'documentId': document.id},
                ),
              ),
            ),

            const SizedBox(width: 12),

            SizedBox(
              width: 200,
              child: AppSecondaryButton(
                label: 'Enviar a revisión',
                onPressed: canEdit
                    ? () async {
                        try {
                          await ref
                              .read(appSessionProvider.notifier)
                              .sendDocumentToReview(document);

                          if (!context.mounted) return;

                          showAppSnackBar(
                            context,
                            'Documento enviado a revisión.',
                          );

                          context.goNamed(AppRouteNames.reviewRequests);
                        } catch (error) {
                          if (!context.mounted) return;

                          if (error is ReviewAlreadyPendingException) {
                            await _showInfoDialog(
                              context,
                              title: 'Revisión pendiente',
                              message:
                                  'Este documento ya fue enviado a revisión y todavía está pendiente de aprobación o rechazo.',
                            );
                          } else if (error is NoDocumentChangesException) {
                            await _showInfoDialog(
                              context,
                              title: 'No hay cambios',
                              message:
                                  'No se puede enviar el documento a revisión porque no tiene cambios nuevos desde la última versión publicada.',
                            );
                          } else {
                            await _showInfoDialog(
                              context,
                              title: 'No pudimos enviar el documento',
                              message:
                                  'Ocurrió un problema al intentar enviar el documento a revisión. Probá nuevamente.',
                            );
                          }
                        }
                      }
                    : null,
              ),
            ),
            if (canUnlock) ...[
              const SizedBox(width: 12),
              SizedBox(
                width: 180,
                child: AppSecondaryButton(
                  label: 'Desbloquear',
                  onPressed: () async {
                    try {
                      await ref
                          .read(appSessionProvider.notifier)
                          .unlockDocument(documentId: document.id);

                      if (!context.mounted) return;

                      showAppSnackBar(context, 'Documento desbloqueado.');
                    } catch (_) {
                      if (!context.mounted) return;

                      showAppSnackBar(
                        context,
                        'No tenés permisos para desbloquear este documento.',
                      );
                    }
                  },
                ),
              ),
            ],

            // 👉 Empuja Eliminar al extremo derecho
            const Spacer(),

            // 🗑️ Eliminar documento (derecha, rojo, recto, mismo tamaño)
            // 🗑️ Eliminar documento (mismo tamaño que los demás)
            SizedBox(
              width: 200,
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: canEditNow
                      ? () => _confirmDelete(context, ref, document)
                      : null,
                  splashColor: Colors.red.withOpacity(0.1),
                  child: Container(
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 18, // ✅ MISMO padding que AppSecondaryButton
                    ),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.red),
                      borderRadius: BorderRadius.zero,
                    ),
                    child: const Text(
                      'Eliminar',
                      style: TextStyle(
                        color: Colors.red,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 28),
        const Text('Contenido'),
        const SizedBox(height: 8),
        const Divider(thickness: 2),

        DocumentMarkdownCard(markdown: document.markdownContent),
      ],
    );
  }

  bool _canEditDocument(AppUser user, DocumentDetail document) {
    return user.role.canEditDocuments || user.id == document.ownerId;
  }
}

Future<void> _confirmDelete(
  BuildContext context,
  WidgetRef ref,
  DocumentDetail document,
) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) {
      return AlertDialog(
        title: const Text('Eliminar documento'),
        content: const Text('¿Estás seguro? Esta acción no se puede deshacer.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Eliminar'),
          ),
        ],
      );
    },
  );

  if (confirmed != true) return;

  await _deleteDocument(context, ref, document.id);
}

Future<void> _deleteDocument(
  BuildContext context,
  WidgetRef ref,
  String documentId,
) async {
  try {
    await ref.read(appSessionProvider.notifier).deleteDocument(documentId);

    if (!context.mounted) return;

    showAppSnackBar(context, 'Documento eliminado correctamente');

    context.goNamed(AppRouteNames.documentsExplorer);
  } catch (_) {
    if (!context.mounted) return;

    showAppSnackBar(context, 'No se pudo eliminar el documento');
  }
}

Future<void> _showInfoDialog(
  BuildContext context, {
  required String title,
  required String message,
}) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Entendido'),
          ),
        ],
      );
    },
  );
}
