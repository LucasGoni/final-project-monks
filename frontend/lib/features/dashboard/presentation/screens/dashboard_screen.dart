import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:monk_doc/core/router/app_route_names.dart';
import 'package:monk_doc/core/widgets/async_state_widgets.dart';
import 'package:monk_doc/core/widgets/page_container.dart';
import 'package:monk_doc/core/widgets/page_header.dart';
import 'package:monk_doc/core/widgets/app_text_field.dart';
import 'package:monk_doc/features/dashboard/presentation/widgets/dashboard_action_card.dart';
import 'package:monk_doc/features/dashboard/presentation/widgets/recent_document_card.dart';
import 'package:monk_doc/features/search/presentation/widgets/search_result_card.dart';
import 'package:monk_doc/shared/enums/ui_state_variant.dart';
import 'package:monk_doc/shared/models/dashboard_item.dart';
import 'package:monk_doc/shared/models/document_node.dart';
import 'package:monk_doc/shared/models/search_result_item.dart';
import 'package:monk_doc/shared/providers/app_providers.dart' as providers;


/// Home principal del producto.
/// - Acciones rápidas
/// - Bienvenida con nombre real
/// - Documentos recientes desde Firestore
class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({required this.variant, super.key});

  final UiStateVariant variant;

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    // Acciones rápidas (mock por ahora, no afecta)
    final actions = ref.watch(providers.dashboardActionsProvider(widget.variant));

    // ✅ DOCUMENTOS RECIENTES REALES DESDE FIRESTORE
    final recentDocs = ref.watch(providers.recentDocumentsFirestoreProvider);

    // ✅ Perfil real (fullName desde colección `users`)
    final profile = ref.watch(providers.profileProvider(widget.variant));

    final AsyncValue<List<SearchResultItem>> results =
        ref.watch(providers.firestoreSearchProvider(_query));

    return PageContainer(
      child: ListView(
        children: <Widget>[
          const SizedBox(height: 8),

          /// Bienvenida dinámica
          profile.when(
            data: (user) => Text(
              '¡Bienvenido, ${user.fullName}!',
              style: const TextStyle(
                fontSize: 48,
                fontWeight: FontWeight.w700,
              ),
            ),
            loading: () => const SizedBox(
              height: 56,
              child: LinearProgressIndicator(),
            ),
            error: (_, _) => const Text(
              '¡Bienvenido!',
              style: TextStyle(
                fontSize: 48,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),

          const SizedBox(height: 12),
          const Text('¿Qué querés hacer hoy?'),
          const SizedBox(height: 24),

          _buildActions(context, actions),

          const SizedBox(height: 32),

          // Barra de búsqueda (reutiliza el provider existente)
          AppTextField(
            hintText: 'Buscar documentación...',
            onChanged: (value) {
              setState(() {
                _query = value.toLowerCase().trim();
              });
            },
          ),

          if (_query.isNotEmpty) ...[
            const SizedBox(height: 20),
            const Text('Resultados'),
            const SizedBox(height: 16),
            results.when(
              loading: () => const LoadingStateView(),
              error: (_, __) => const ErrorStateView(
                message: 'No pudimos ejecutar la búsqueda.',
              ),
              data: (items) {
                if (items.isEmpty) {
                  return const EmptyStateView(
                    title: 'Sin resultados',
                    message: 'Probá con otra palabra clave.',
                  );
                }

                return Column(
                  children: items
                      .map(
                        (result) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: SearchResultCard(
                            result: result,
                            onTap: () => context.goNamed(
                              AppRouteNames.documentDetail,
                              pathParameters: <String, String>{
                                'documentId': result.doc.id,
                              },
                            ),
                          ),
                        ),
                      )
                      .toList(),
                );
              },
            ),
          ],

          const SizedBox(height: 32),

          PageHeader(
            title: 'Documentos recientes',
            action: TextButton(
              onPressed: () =>
                  context.goNamed(AppRouteNames.documentsExplorer),
              child: const Text('Ver todos ›'),
            ),
          ),

          const SizedBox(height: 16),

          _buildRecentDocuments(context, recentDocs),
        ],
      ),
    );
  }

  /// Acciones rápidas del dashboard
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
                      }
                    },
                  ),
                ),
              )
              .toList(),
        );
      },
      error: (_, _) =>
          const ErrorStateView(message: 'No pudimos cargar el dashboard.'),
      loading: () => const LoadingStateView(),
    );
  }

  /// Listado de documentos recientes (Firestore real)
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
                  child: RecentDocumentCard(
                    document: doc,
                    onTap: () => context.goNamed(
                      AppRouteNames.documentDetail,
                      pathParameters: <String, String>{
                        'documentId': doc.id,
                      },
                    ),
                  ),
                ),
              )
              .toList(),
        );
      },
      error: (_, _) =>
          const ErrorStateView(message: 'No pudimos cargar los recientes.'),
      loading: () => const LoadingStateView(),
    );
  }
}
