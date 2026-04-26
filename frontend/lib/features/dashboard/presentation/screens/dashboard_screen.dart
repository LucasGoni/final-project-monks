import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:monk_doc/core/router/app_route_names.dart';
import 'package:monk_doc/core/widgets/async_state_widgets.dart';
import 'package:monk_doc/core/widgets/page_container.dart';
import 'package:monk_doc/core/widgets/page_header.dart';
import 'package:monk_doc/features/dashboard/presentation/widgets/dashboard_action_card.dart';
import 'package:monk_doc/shared/enums/ui_state_variant.dart';
import 'package:monk_doc/shared/models/dashboard_item.dart';
import 'package:monk_doc/shared/models/document_node.dart';
import 'package:monk_doc/shared/providers/app_providers.dart';

/// Muestra la home principal del producto con accesos rápidos.
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({required this.variant, super.key});

  final UiStateVariant variant;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final actions = ref.watch(dashboardActionsProvider(variant));
    final recentDocs = ref.watch(recentDocumentsProvider(variant));

    return PageContainer(
      child: ListView(
        children: <Widget>[
          const SizedBox(height: 8),
          const Text(
            '¡Bienvenido, Juan!',
            style: TextStyle(fontSize: 48, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          const Text('¿Qué querés hacer hoy?'),
          const SizedBox(height: 24),
          _buildActions(context, actions),
          const SizedBox(height: 32),
          PageHeader(
            title: 'Documentos recientes',
            action: TextButton(
              onPressed: () => context.goNamed(AppRouteNames.documentsExplorer),
              child: const Text('Ver todos ›'),
            ),
          ),
          const SizedBox(height: 16),
          _buildRecentDocuments(context, recentDocs),
        ],
      ),
    );
  }

  /// Resuelve la sección de acciones rápidas del dashboard.
  Widget _buildActions(
    BuildContext context,
    AsyncValue<List<DashboardItem>> actions,
  ) {
    return actions.when(
      data: (items) {
        if (items.isEmpty) {
          return const EmptyStateView(
            title: 'Sin accesos rápidos',
            message: 'Todavía no hay acciones disponibles.',
          );
        }

        return Column(
          children: items
              .map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: DashboardActionCard(
                    item: item,
                    onTap: () {
                      if (item.id == 'docs') {
                        context.goNamed(AppRouteNames.documentsExplorer);
                      } else if (item.id == 'search') {
                        context.goNamed(AppRouteNames.search);
                      } else {
                        context.goNamed(
                          AppRouteNames.documentEditor,
                          pathParameters: <String, String>{
                            'documentId': 'doc-ga4',
                          },
                        );
                      }
                    },
                  ),
                ),
              )
              .toList(),
        );
      },
      error: (error, stackTrace) =>
          const ErrorStateView(message: 'No pudimos cargar el dashboard.'),
      loading: () => const LoadingStateView(),
    );
  }

  /// Resuelve la lista de documentos recientes.
  Widget _buildRecentDocuments(
    BuildContext context,
    AsyncValue<List<DocumentNode>> recentDocs,
  ) {
    return recentDocs.when(
      data: (items) {
        if (items.isEmpty) {
          return const EmptyStateView(
            title: 'Sin actividad reciente',
            message: 'Todavía no hay documentos actualizados.',
          );
        }

        return Column(
          children: items
              .map(
                (doc) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: DashboardActionCard(
                    item: DashboardItem(
                      id: doc.id,
                      title: doc.name,
                      description: doc.updatedLabel,
                      iconKey: 'document',
                    ),
                    onTap: () => context.goNamed(
                      AppRouteNames.documentDetail,
                      pathParameters: <String, String>{'documentId': doc.id},
                    ),
                  ),
                ),
              )
              .toList(),
        );
      },
      error: (error, stackTrace) =>
          const ErrorStateView(message: 'No pudimos cargar los recientes.'),
      loading: () => const LoadingStateView(),
    );
  }
}
