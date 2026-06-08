import 'dart:math' as math;
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:monk_doc/core/notifications/app_notifications.dart';
import 'package:monk_doc/core/router/app_route_names.dart';
import 'package:monk_doc/core/widgets/app_buttons.dart';
import 'package:monk_doc/core/widgets/app_feedback.dart';
import 'package:monk_doc/core/widgets/async_state_widgets.dart';
import 'package:monk_doc/core/widgets/breadcrumbs.dart';
import 'package:monk_doc/core/widgets/page_container.dart';
import 'package:monk_doc/features/documents/presentation/widgets/document_markdown_card.dart';
import 'package:monk_doc/features/documents/presentation/widgets/document_metadata_card.dart';
import 'package:monk_doc/shared/enums/ui_state_variant.dart';
import 'package:monk_doc/shared/errors/review_already_pending_exception.dart';
import 'package:monk_doc/shared/models/user_role.dart';
import 'package:monk_doc/shared/models/document_detail.dart';
import 'package:monk_doc/shared/models/document_node.dart';
import 'package:monk_doc/shared/providers/document_access_policy_provider.dart';
import 'package:monk_doc/shared/providers/app_providers.dart';
import 'package:monk_doc/shared/models/document_version.dart';

enum _DocMode { view, edit }

class DocumentDetailScreen extends ConsumerStatefulWidget {
  const DocumentDetailScreen({
    required this.documentId,
    required this.variant,
    this.startInEdit = false,
    super.key,
  });

  final String documentId;
  final UiStateVariant variant;
  final bool startInEdit;

  @override
  ConsumerState<DocumentDetailScreen> createState() =>
      _DocumentDetailScreenState();
}

class _DocumentDetailScreenState extends ConsumerState<DocumentDetailScreen> {
  _DocMode _mode = _DocMode.view;
  bool _startInEditTriggered = false;
  DocumentDetail? _latestDoc;

  @override
  Widget build(BuildContext context) {
    final docAsync = ref.watch(
      firestoreDocumentDetailStreamProvider(widget.documentId),
    );

    return PageContainer(
      child: docAsync.when(
        loading: () => const LoadingStateView(),
        error: (_, _) =>
            const ErrorStateView(message: 'No pudimos cargar el documento.'),
        data: (doc) {
          _latestDoc = doc;

          if (widget.startInEdit && !_startInEditTriggered) {
            _startInEditTriggered = true;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) _enterEditMode(doc);
            });
          }

          if (_mode == _DocMode.edit) {
            return _EditBody(
              key: ValueKey(doc.id + doc.versionLabel),
              document: doc,
              onSaved: () => setState(() => _mode = _DocMode.view),
              onCancel: _cancelEdit,
            );
          }

          return _ViewBody(
            document: doc,
            onEditPressed: () => _enterEditMode(doc),
          );
        },
      ),
    );
  }

  Future<void> _enterEditMode(DocumentDetail doc) async {
    try {
      await ref
          .read(appSessionProvider.notifier)
          .tryEditDocument(document: doc);
      if (!mounted) return;
      setState(() => _mode = _DocMode.edit);
    } catch (e) {
      if (!mounted) return;
      showAppError(context, e);
    }
  }

  Future<void> _cancelEdit() async {
    try {
      final doc = _latestDoc;
      if (doc != null) {
        await ref.read(appSessionProvider.notifier).tryUnlockDocument(doc);
      }
    } catch (_) {}
    if (!mounted) return;
    setState(() => _mode = _DocMode.view);
  }
}

class _ViewBody extends ConsumerWidget {
  const _ViewBody({
    required this.document,
    required this.onEditPressed,
  });

  final DocumentDetail document;
  final VoidCallback onEditPressed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentUser = ref.read(appSessionProvider).currentUser;
    final policy = ref.read(documentAccessPolicyProvider);
    final versionsAsync = ref.watch(
      firestoreDocumentVersionsProvider(document.id),
    );
    final canEditNow = policy.canEditNow(document, currentUser);
    final canUnlock = policy.canUnlockDocument(document, currentUser);
    final isLockedByOther = policy.isLockedByOther(document, currentUser);

    final hasUnpublishedChanges =
        document.markdownContent.trim().isNotEmpty &&
        document.markdownContent.trim() !=
            document.publishedMarkdownContent.trim();

    final unpublishedChangesMessage = document.status == 'Rechazado'
        ? 'Este documento tiene cambios rechazados. Revisá el feedback y corregilo antes de volver a enviarlo a revisión.'
        : 'Este documento tiene cambios sin publicar. Enviá el documento a revisión para que puedan aprobarlos.';

    ///////////////////////////////////////////////////////////////////////////////////////////////////////
final isSharedView = !document.isOwnedBy(currentUser.id);

final contentToShow =
    isSharedView
        ? (document.publishedMarkdownContent ?? '')
        : document.status == 'Publicado'
            ? (document.publishedMarkdownContent ?? '')
            : document.markdownContent;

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

        if (isLockedByOther)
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
          )
        else if (document.isLockedValid)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Row(
              children: [
                const Icon(Icons.lock_outline, color: Colors.blueGrey),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    currentUser.id == document.lockedByUserId
                        ? 'Estás editando este documento.'
                        : 'Documento en edición.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Colors.blueGrey,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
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
              color: Colors.orange.withValues(alpha: 0.12),
              border: Border.all(color: Colors.orange),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Row(
              children: [
                const Icon(Icons.warning_amber_rounded, color: Colors.orange),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    unpublishedChangesMessage,
                    style: const TextStyle(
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
            SizedBox(
              width: 150,
              child: AppPrimaryButton(
                label: 'Editar',
                onPressed: canEditNow ? onEditPressed : null,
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
                onPressed: policy.canSubmitReview(document, currentUser)
                    ? () => _onSendToReview(context, ref, document)
                    : null,
              ),
            ),

            if (canUnlock) ...[
              const SizedBox(width: 12),
              SizedBox(
                width: 180,
                child: AppSecondaryButton(
                  label: 'Desbloquear',
                  onPressed: () => _onUnlockPressed(context, ref, document),
                ),
              ),
            ],

            const Spacer(),

            SizedBox(
              width: 200,
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: canEditNow
                      ? () => _confirmDelete(context, ref, document)
                      : null,
                  splashColor: Colors.red.withValues(alpha: 0.1),
                  child: Container(
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 18,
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

        DocumentMarkdownCard(markdown: contentToShow),
      ],
    );
  }
}

Future<void> _onSendToReview(
  BuildContext context,
  WidgetRef ref,
  DocumentDetail document,
) async {
  try {
    await ref
        .read(appSessionProvider.notifier)
        .trySendDocumentToReview(document);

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
            'Este documento ya fue enviado a revisión y todavía está pendiente de aprobación o rechazo.',
      );
    } else {
      final rawMessage = error.toString();
      final message = rawMessage.startsWith('Exception: ')
          ? rawMessage.substring('Exception: '.length)
          : 'No se pudo enviar el documento a revisión. Verificá que tenga cambios nuevos y que no exista una revisión pendiente.';
      await showInfoDialog(
        context: context,
        title: 'No pudimos enviar el documento',
        message: message,
      );
    }
  }
}

Future<void> _onUnlockPressed(
  BuildContext context,
  WidgetRef ref,
  DocumentDetail document,
) async {
  try {
    await ref.read(appSessionProvider.notifier).tryUnlockDocument(document);

    if (!context.mounted) return;

    showAppSuccess(context, 'Documento desbloqueado.');
  } catch (e) {
    if (!context.mounted) return;
    showAppError(context, e);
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
  if (!context.mounted) return;

  await _onDeletePressed(context, ref, document.id);
}

Future<void> _onDeletePressed(
  BuildContext context,
  WidgetRef ref,
  String documentId,
) async {
  try {
    await ref.read(appSessionProvider.notifier).tryDeleteDocument(documentId);

    if (!context.mounted) return;

    showAppSuccess(context, 'Documento eliminado correctamente');
    context.goNamed(AppRouteNames.documentsExplorer);
  } catch (e) {
    if (!context.mounted) return;
    showAppError(context, e);
  }
}
