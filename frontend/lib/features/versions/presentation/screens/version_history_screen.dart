import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:monk_doc/core/router/app_route_names.dart';
import 'package:monk_doc/core/widgets/app_feedback.dart';
import 'package:monk_doc/core/widgets/async_state_widgets.dart';
import 'package:monk_doc/core/widgets/breadcrumbs.dart';
import 'package:monk_doc/core/widgets/page_container.dart';
import 'package:monk_doc/shared/enums/ui_state_variant.dart';
import 'package:monk_doc/shared/models/document_detail.dart';
import 'package:monk_doc/shared/models/document_version.dart';
import 'package:monk_doc/shared/providers/app_providers.dart';


/// ---------------------------------------------------------------------------
/// Pantalla que muestra el historial de versiones de un documento.
///
/// Importante:
/// - No guarda textos de UI en el modelo
/// - Deriva breadcrumb y labels desde DocumentDetail
/// - Consume dos providers:
///   1. DocumentDetail   → metadata del documento
///   2. VersionsProvider → historial de versiones
/// ---------------------------------------------------------------------------
class VersionHistoryScreen extends ConsumerWidget {
  const VersionHistoryScreen({
    required this.documentId,
    required this.variant,
    super.key,
  });

  /// ID del documento a visualizar
  final String documentId;

  /// Variante de UI (mock, loading, error, success)
  final UiStateVariant variant;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final versions = ref.watch(
      firestoreDocumentVersionsProvider(documentId),
    );

    final document = ref.watch(
      firestoreDocumentDetailProvider(documentId),
    );

    return PageContainer(
      /// Primero resolvemos el documento
      /// (sin documento no podemos armar el breadcrumb)
      child: document.when(
        data: (doc) => versions.when(
          data: (items) => _HistoryView(
            document: doc,
            documentId: documentId,
            versions: items,
          ),
          error: (_, _) => const ErrorStateView(
            message: 'No pudimos cargar las versiones.',
          ),
          loading: () => const LoadingStateView(),
        ),
        error: (_, _) => const ErrorStateView(
          message: 'No pudimos cargar el documento.',
        ),
        loading: () => const LoadingStateView(),
      ),
    );
  }
}

/// ---------------------------------------------------------------------------
/// Vista interna del historial de versiones.
///
/// Recibe:
/// - DocumentDetail → para breadcrumb y contexto
/// - List<DocumentVersion> → para renderizar el listado
/// ---------------------------------------------------------------------------
class _HistoryView extends StatelessWidget {
  const _HistoryView({
    required this.document,
    required this.documentId,
    required this.versions,
  });

  /// Documento actual (metadata pura)
  final DocumentDetail document;

  /// ID del documento (para navegación)
  final String documentId;

  /// Historial de versiones
  final List<DocumentVersion> versions;

  @override
  Widget build(BuildContext context) {
    final currentVersion = versions.where((version) => version.isCurrent).isEmpty
        ? null
        : versions.where((version) => version.isCurrent).first;

    if (versions.isEmpty) {
      return const EmptyStateView(
        title: 'Sin versiones',
        message: 'Todavía no hay historial para este documento.',
        child: true,//____________________________________________________________________________
      );
    }

    return ListView(
      children: <Widget>[
        /// -------------------------------------------------------------------
        /// Breadcrumb DERIVADO
        ///
        /// Regla:
        /// - ❌ No se guarda breadcrumb en el modelo
        /// - ✅ Se arma en UI desde datos puros
        ///
        /// Fuente de verdad:
        /// - category
        /// - title
        /// -------------------------------------------------------------------
        Breadcrumbs(
          text:
              'Documentación › ${document.category} › ${document.title}',
        ),

        const SizedBox(height: 16),

        Text(
          'Historial de versiones',
          style: Theme.of(context).textTheme.headlineMedium,
        ),

        const SizedBox(height: 20),

        /// -------------------------------------------------------------------
        /// Listado de versiones
        /// -------------------------------------------------------------------
        ...versions.map(
          (version) {
            final compareTarget = version.isCurrent
                ? (versions.where((item) => !item.isCurrent).isEmpty
                    ? null
                    : versions.where((item) => !item.isCurrent).first)
                : version;

            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: InkWell(
                onTap: compareTarget == null || currentVersion == null
                    ? () => showAppSnackBar(
                          context,
                          'Necesitás al menos dos versiones para comparar.',
                        )
                    : () => context.goNamed(
                          AppRouteNames.versionsCompare,
                          pathParameters: <String, String>{
                            'documentId': documentId,
                          },
                          queryParameters: <String, String>{
                            'left': currentVersion.id,
                            'right': compareTarget.id,
                          },
                        ),
                child: Container(
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: Theme.of(context).dividerColor,
                    ),
                  ),
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      /// Etiqueta de versión
                      Text(
                        '${version.versionLabel}'
                        '${version.isCurrent ? ' (actual)' : ''}',
                      ),

                      const SizedBox(height: 8),

                      /// Autor y fecha (metadata histórica)
                      Text(
                        '${version.author} • ${version.createdAtLabel}',
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
