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

import 'package:monk_doc/features/documents/data/application/documents_controller.dart';

/// ---------------------------------------------------------------------------
/// 🧠 RESTORE VERSION SCREEN
///
/// Esta pantalla:
/// ✅ Muestra confirmación para restaurar una versión
/// ✅ Carga la versión desde Firestore
/// ✅ Maneja fallback si falla la consulta directa
/// ✅ Ejecuta acción de restore mediante Controller
///
/// Arquitectura:
/// UI → Controller → Service → Cloud Function
/// ---------------------------------------------------------------------------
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
  /// 🔹 Estado local solo para UI (loading del botón)
  bool _isRestoring = false;

  @override
  Widget build(BuildContext context) {
    /// 🔍 Provider que trae UNA versión específica
    final versionById = ref.watch(
      firestoreDocumentVersionProvider((
        documentId: widget.documentId,
        versionId: widget.versionId,
      )),
    );

    /// 🔍 Provider que trae TODO el historial (fallback)
    final versionsList = ref.watch(
      firestoreDocumentVersionsProvider(widget.documentId),
    );

    return PageContainer(
      /// 🧠 Resolución principal:
      /// 1. Intentamos traer la versión directa
      /// 2. Si falla → usamos historial
      child: versionById.when(
        data: (item) => _RestoreView(
          documentId: widget.documentId,
          isRestoring: _isRestoring,
          onRestore: () => _restoreVersion(item),
          version: item,
        ),

        /// ⏳ Loading principal
        loading: () => const LoadingStateView(),

        /// ❌ Error → fallback al historial
        error: (error, stackTrace) {
          debugPrint('No pudimos cargar la versión por id: $error');
          debugPrintStack(stackTrace: stackTrace);

          return versionsList.when(
            data: (list) {
              /// 🔍 Buscamos manualmente la versión dentro del historial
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

            /// ⏳ Loading fallback
            loading: () => const LoadingStateView(),

            /// ❌ Error fallback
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

  /// -------------------------------------------------------------------------
  /// 🔍 Busca una versión dentro del historial
  ///
  /// ⚠️ Se usa como fallback cuando falla la carga directa
  /// Permite:
  /// - resolver por ID
  /// - resolver por versionLabel (casos legacy / query params)
  /// -------------------------------------------------------------------------
  DocumentVersion? _resolveVersionFromHistory(List<DocumentVersion> versions) {
    for (final version in versions) {
      if (version.id == widget.versionId ||
          version.versionLabel == widget.versionId) {
        return version;
      }
    }
    return null;
  }

  /// -------------------------------------------------------------------------
  /// ♻️ RESTORE VERSION (acción principal)
  ///
  /// Flujo:
  /// 1. Validación rápida (UI)
  /// 2. Llama al Controller ✅
  /// 3. Backend ejecuta Cloud Function ✅
  /// 4. Manejo de éxito/error
  /// -------------------------------------------------------------------------
  Future<void> _restoreVersion(DocumentVersion version) async {
    /// ⚠️ Validación simple UX (no backend)
    if (version.isCurrent) {
      showAppInfo(context, 'Esa versión ya es la actual.');
      return;
    }

    setState(() => _isRestoring = true);

    try {
      /// ✅ NUEVA ARQUITECTURA:
      /// UI → Controller → Service → Cloud Function
      await ref.read(documentsControllerProvider).restoreVersion(
        documentId: widget.documentId,
        versionId: version.id,
      );

      if (!mounted) {
        return;
      }

      /// ✅ Feedback de éxito
      showAppSuccess(
        context,
        'Se restauró ${version.versionLabel} como nueva versión actual.',
      );

      /// 🔁 Redirección al documento actualizado
      context.goNamed(
        AppRouteNames.documentDetail,
        pathParameters: <String, String>{
          'documentId': widget.documentId,
        },
      );
    } catch (_) {
      if (!mounted) {
        return;
      }

      /// ❌ Feedback de error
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

/// ---------------------------------------------------------------------------
/// 🎨 UI PURA (SIN LÓGICA)
///
/// Muestra:
/// - Confirmación visual
/// - Datos de la versión
/// - Botones de acción
/// ---------------------------------------------------------------------------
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

            /// 🏷️ Título
            Text(
              'Restaurar versión',
              style: Theme.of(context).textTheme.headlineMedium,
            ),

            const SizedBox(height: 18),

            /// ❓ Confirmación
            Text(
              '¿Estás seguro que deseás restaurar la versión ${version.versionLabel}?',
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 10),

            /// 📄 Metadata
            Text(
              'Autor: ${version.author} · ${version.createdAtLabel}',
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 10),

            /// ℹ️ Explicación
            const Text(
              'Se creará una nueva versión actual con el contenido histórico seleccionado.',
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 28),

            /// ✅ CTA principal
            AppPrimaryButton(
              label: isRestoring
                  ? 'Restaurando...'
                  : 'Restaurar ${version.versionLabel}',
              onPressed: isRestoring || version.isCurrent ? null : onRestore,
            ),

            const SizedBox(height: 12),

            /// ❌ Cancelar
            AppSecondaryButton(
              label: 'Cancelar',
              onPressed: () => context.goNamed(
                AppRouteNames.versionsHistory,
                pathParameters: <String, String>{
                  'documentId': documentId
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
