import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:monk_doc/core/router/app_route_names.dart';
import 'package:monk_doc/core/widgets/app_buttons.dart';
import 'package:monk_doc/core/widgets/app_feedback.dart';
import 'package:monk_doc/core/widgets/async_state_widgets.dart';
import 'package:monk_doc/core/widgets/page_container.dart';
import 'package:monk_doc/core/widgets/page_header.dart';
import 'package:monk_doc/features/documents/presentation/widgets/document_list_item.dart';
import 'package:monk_doc/features/documents/presentation/widgets/document_tree_panel.dart';
import 'package:monk_doc/shared/enums/ui_state_variant.dart';
import 'package:monk_doc/shared/models/document_node.dart';
import 'package:monk_doc/shared/providers/app_providers.dart';

/// Muestra el explorador documental con árbol lateral y listado principal.
class DocumentsExplorerScreen extends ConsumerWidget {
  const DocumentsExplorerScreen({required this.variant, super.key});

  final UiStateVariant variant;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tree = ref.watch(documentTreeProvider(variant));
    final listing = ref.watch(documentListingProvider(variant));
    final isWide = MediaQuery.sizeOf(context).width > 1280;

    return PageContainer(
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            PageHeader(
              title: 'Documentación',
              action: SizedBox(
                width: 120,
                child: AppPrimaryButton(
                  label: '+ Nuevo',
                  onPressed: () => _showCreateDocumentDialog(context, ref),
                ),
              ),
            ),
            const SizedBox(height: 24),
            if (isWide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  SizedBox(width: 280, child: _buildTree(context, ref, tree)),
                  const SizedBox(width: 20),
                  Expanded(child: _buildListing(listing)),
                ],
              )
            else ...<Widget>[
              _buildTree(context, ref, tree),
              const SizedBox(height: 20),
              _buildListing(listing),
            ],
          ],
        ),
      ),
    );
  }

  /// Resuelve el árbol lateral de carpetas.
  Widget _buildTree(
    BuildContext context,
    WidgetRef ref,
    AsyncValue<List<DocumentNode>> tree,
  ) {
    return tree.when(
      data: (items) => items.isEmpty
          ? const EmptyStateView(
              title: 'Sin carpetas',
              message: 'Todavía no hay estructura documental.',
            )
          : DocumentTreePanel(
              tree: items,
              onCreateFolder: () => _showCreateFolderDialog(context, ref),
            ),
      error: (error, stackTrace) =>
          const ErrorStateView(message: 'No pudimos cargar el árbol.'),
      loading: () => const LoadingStateView(),
    );
  }

  /// Resuelve el listado principal del explorador.
  Widget _buildListing(AsyncValue<List<DocumentNode>> listing) {
    return listing.when(
      data: (items) => items.isEmpty
          ? const EmptyStateView(
              title: 'Sin documentos',
              message: 'Todavía no hay documentos en esta carpeta.',
            )
          : Column(
              children: items
                  .map(
                    (item) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: DocumentListItem(document: item),
                    ),
                  )
                  .toList(),
            ),
      error: (error, stackTrace) =>
          const ErrorStateView(message: 'No pudimos cargar los documentos.'),
      loading: () => const LoadingStateView(),
    );
  }

  /// Muestra un flujo mock para crear un documento desde el explorador.
  Future<void> _showCreateDocumentDialog(BuildContext context, WidgetRef ref) {
    final controller = TextEditingController();

    return showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            width: 460,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              border: Border.all(color: Theme.of(context).dividerColor),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Nuevo documento',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: controller,
                  decoration: const InputDecoration(
                    hintText: 'Nombre del documento',
                  ),
                ),
                const SizedBox(height: 24),
                AppPrimaryButton(
                  label: 'Crear y abrir',
                  onPressed: () async {
                    final name = controller.text.trim().isEmpty
                        ? 'Nuevo documento'
                        : controller.text.trim();
                    final detail = await ref
                        .read(appSessionProvider.notifier)
                        .createDocument(name);
                    if (!context.mounted) {
                      return;
                    }
                    Navigator.of(dialogContext).pop();
                    context.goNamed(
                      AppRouteNames.documentEditor,
                      pathParameters: <String, String>{'documentId': detail.id},
                    );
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

  /// Muestra un flujo mock para crear una carpeta.
  Future<void> _showCreateFolderDialog(BuildContext context, WidgetRef ref) {
    final controller = TextEditingController();

    return showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            width: 460,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              border: Border.all(color: Theme.of(context).dividerColor),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Nueva carpeta',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: controller,
                  decoration: const InputDecoration(
                    hintText: 'Nombre de carpeta',
                  ),
                ),
                const SizedBox(height: 24),
                AppPrimaryButton(
                  label: 'Crear carpeta',
                  onPressed: () async {
                    final name = controller.text.trim().isEmpty
                        ? 'Nueva carpeta'
                        : controller.text.trim();
                    await ref
                        .read(appSessionProvider.notifier)
                        .createFolder(name);
                    if (!context.mounted) {
                      return;
                    }
                    Navigator.of(dialogContext).pop();
                    showAppSnackBar(context, 'Carpeta creada.');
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
}
