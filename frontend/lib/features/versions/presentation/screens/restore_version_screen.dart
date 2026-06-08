import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:monk_doc/core/notifications/app_notifications.dart';
import 'package:monk_doc/core/router/app_route_names.dart';
import 'package:monk_doc/core/widgets/app_buttons.dart';
import 'package:monk_doc/core/widgets/async_state_widgets.dart';
import 'package:monk_doc/core/widgets/page_container.dart';
import 'package:monk_doc/shared/models/document_version.dart';
import 'package:monk_doc/shared/providers/app_providers.dart';

/// Presenta la confirmación previa a restaurar una versión.
class RestoreVersionScreen extends ConsumerStatefulWidget {
  const RestoreVersionScreen({
    required this.documentId,
    required this.versionId,
    super.key,
  });

  final String documentId;
  final String versionId;

  @override
  ConsumerState<RestoreVersionScreen> createState() =>
      _RestoreVersionScreenState();
}

class _RestoreVersionScreenState extends ConsumerState<RestoreVersionScreen> {
  bool _isRestoring = false;

  @override
  Widget build(BuildContext context) {
    final versionById = ref.watch(
      firestoreDocumentVersionProvider((
        documentId: widget.documentId,
        versionId: widget.versionId,
      )),
    );
    final versionsList = ref.watch(
      firestoreDocumentVersionsProvider(widget.documentId),
    );

    return PageContainer(
      child: versionById.when(
        data: (item) => _RestoreView(
          documentId: widget.documentId,
          isRestoring: _isRestoring,
          onRestore: () => _restoreVersion(item),
          version: item,
        ),
        loading: () => const LoadingStateView(),
        error: (error, stackTrace) {
          debugPrint('No pudimos cargar la versión por id: $error');
          debugPrintStack(stackTrace: stackTrace);
          return versionsList.when(
            data: (list) {
              final found = _resolveVersionFromHistory(list);
              if (found == null) {
                return const ErrorStateView(
                  message: 'No pudimos cargar la versión a restaurar.',
                );
              }

              return _RestoreView(
                documentId: widget.documentId,
                isRestoring: _isRestoring,
                onRestore: () => _restoreVersion(found),
                version: found,
              );
            },
            loading: () => const LoadingStateView(),
            error: (error, stackTrace) {
              debugPrint('No pudimos cargar el historial: $error');
              debugPrintStack(stackTrace: stackTrace);
              return const ErrorStateView(
                message: 'No pudimos cargar la versión a restaurar.',
              );
            },
          );
        },
      ),
    );
  }

  DocumentVersion? _resolveVersionFromHistory(List<DocumentVersion> versions) {
    for (final version in versions) {
      if (version.id == widget.versionId ||
          version.versionLabel == widget.versionId) {
        return version;
      }
    }
    return null;
  }

  Future<void> _restoreVersion(DocumentVersion version) async {
    if (version.isCurrent) {
      showAppInfo(context, 'Esa versión ya es la actual.');
      return;
    }

    setState(() => _isRestoring = true);
    try {
      await ref
          .read(appSessionProvider.notifier)
          .restoreDocumentVersion(
            documentId: widget.documentId,
            versionId: version.id,
          );

      if (!mounted) {
        return;
      }

      showAppSuccess(
        context,
        'Se restauró ${version.versionLabel} como nueva versión actual.',
      );
      context.goNamed(
        AppRouteNames.documentDetail,
        pathParameters: <String, String>{'documentId': widget.documentId},
      );
    } catch (_) {
      if (!mounted) {
        return;
      }
      showAppErrorMessage(
        context,
        'No pudimos restaurar la versión seleccionada.',
      );
    } finally {
      if (mounted) {
        setState(() => _isRestoring = false);
      }
    }
  }
}

class _RestoreView extends StatelessWidget {
  const _RestoreView({
    required this.documentId,
    required this.version,
    required this.isRestoring,
    required this.onRestore,
  });

  final String documentId;
  final DocumentVersion version;
  final bool isRestoring;
  final Future<void> Function() onRestore;

  @override
  Widget build(BuildContext context) {
    return Center(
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
              '¿Estás seguro que deseás restaurar la versión ${version.versionLabel}?',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            Text(
              'Autor: ${version.author} · ${version.createdAtLabel}',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            const Text(
              'Se creará una nueva versión actual con el contenido histórico seleccionado.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 28),
            AppPrimaryButton(
              label: isRestoring
                  ? 'Restaurando...'
                  : 'Restaurar ${version.versionLabel}',
              onPressed: isRestoring || version.isCurrent ? null : onRestore,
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
    );
  }
}
