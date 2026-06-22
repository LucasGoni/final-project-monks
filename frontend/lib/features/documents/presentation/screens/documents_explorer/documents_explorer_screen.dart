import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:monk_doc/core/notifications/app_notifications.dart';
import 'package:monk_doc/core/router/app_route_names.dart';
import 'package:monk_doc/core/widgets/async_state_widgets.dart';
import 'package:monk_doc/core/widgets/page_container.dart';
import 'package:monk_doc/features/documents/data/application/documents_controller.dart';
import 'package:monk_doc/features/search/presentation/widgets/search_result_card.dart';
import 'package:monk_doc/shared/enums/ui_state_variant.dart';
import 'package:monk_doc/shared/models/document_node.dart';
import 'package:monk_doc/shared/models/user_role.dart';
import 'package:monk_doc/shared/providers/app_providers.dart';
import 'package:monk_doc/features/documents/presentation/screens/documents_explorer/widgets/explorer_header.dart';
import 'package:monk_doc/features/documents/presentation/screens/documents_explorer/widgets/explorer_search_input.dart';
import 'package:monk_doc/features/documents/presentation/screens/documents_explorer/widgets/explorer_filter_chips.dart';
import 'package:monk_doc/features/documents/presentation/screens/documents_explorer/widgets/explorer_tile.dart';
import 'package:monk_doc/features/documents/presentation/screens/documents_explorer/dialogs/explorer_dialogs.dart';

class DocumentsExplorerScreen extends ConsumerStatefulWidget {
  const DocumentsExplorerScreen({required this.variant, super.key});

  final UiStateVariant variant;

  @override
  ConsumerState<DocumentsExplorerScreen> createState() =>
      _DocumentsExplorerScreenState();
}

class _DocumentsExplorerScreenState
    extends ConsumerState<DocumentsExplorerScreen> {
  DocumentFilter _filter = DocumentFilter.mine;
  String _query = '';

  final List<DocumentNode> _folderStack = [];

  String get currentFolderId =>
      _folderStack.isEmpty ? '' : _folderStack.last.id;

  String? get currentFolderName =>
      _folderStack.isEmpty ? null : _folderStack.last.name;

  List<DocumentNode> _filterItems(
    List<DocumentNode> items,
    String? currentUid,
  ) {
    return items.where((item) {
      if (item.isFolder) {
        if (_filter == DocumentFilter.mine) {
          return item.isPersonalFolder && item.isOwnedBy(currentUid);
        }
        return item.isSharedFolder;
      }

      if (_filter == DocumentFilter.mine) {
        return item.isOwnedBy(currentUid);
      }

      return item.isPublished;
    }).toList();
  }

  bool _canManageCurrentFolder(bool isAdmin) {
    if (_folderStack.isEmpty) return false;
    final folder = _folderStack.last;
    if (folder.isSharedFolder) return isAdmin;
    return true;
  }

  List<DocumentNode> _sortItems(List<DocumentNode> items) {
    final sortedItems = [...items];
    sortedItems.sort((a, b) {
      if (a.isFolder && !b.isFolder) return -1;
      if (!a.isFolder && b.isFolder) return 1;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    return sortedItems;
  }

  void _openNode(BuildContext context, DocumentNode node) {
    if (node.isFolder) {
      setState(() {
        _folderStack.add(node);
      });
      return;
    }

    context.goNamed(
      AppRouteNames.documentDetail,
      pathParameters: {'documentId': node.id},
      queryParameters: {
        'source': _filter == DocumentFilter.shared ? 'shared' : 'mine',
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final listing = ref.watch(
      firestoreDocumentsByParentProvider(currentFolderId),
    );
    final currentUser = ref.watch(firestoreCurrentUserProvider).valueOrNull;
    final isAdmin = currentUser?.role.isAdminRole ?? false;
    final canCreateOwnDocuments =
        currentUser?.role.canCreateOwnDocuments ?? false;
    final isSharedTab = _filter == DocumentFilter.shared;
    final showCreateFolder = !isSharedTab || isAdmin;
    final showCreateDocument = !isSharedTab && canCreateOwnDocuments;
    final showUploadMarkdown = !isSharedTab && canCreateOwnDocuments;
    final canManageFolder = _canManageCurrentFolder(isAdmin);

    return PageContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExplorerHeader(
            title: currentFolderName ?? 'Documentación',
            canManageFolder: currentFolderId.isNotEmpty && canManageFolder,
            showCreateFolder: showCreateFolder,
            showCreateDocument: showCreateDocument,
            showUploadMarkdown: showUploadMarkdown,
            onRename: () {
              if (_folderStack.isNotEmpty) {
                _showRenameFolderDialog(context, _folderStack.last);
              }
            },
            onDelete: listing.maybeWhen(
              data: (items) =>
                  items.isEmpty ? () => _showDeleteFolderDialog(context) : null,
              orElse: () => null,
            ),

            onCreateFolder: () => showCreateFolderDialog(
              context: context,
              ref: ref,
              parentId: currentFolderId,
              isShared: _filter == DocumentFilter.shared,
            ),

            onCreateDocument: () => showCreateDocumentDialog(
              context: context,
              ref: ref,
              parentId: currentFolderId,
              category: currentFolderName ?? 'Documentación',
            ),

            onUploadMarkdown: () => uploadMarkdown(
              context: context,
              ref: ref,
              parentId: currentFolderId,
              category: currentFolderName ?? 'Documentación',
            ),
          ),

          const SizedBox(height: 20),

          ExplorerSearchInput(
            onChanged: (value) {
              setState(() {
                _query = value.toLowerCase().trim();
              });
            },
          ),

          ExplorerFilterChips(
            selected: _filter,
            onChanged: (newFilter) {
              setState(() {
                _filter = newFilter;
                _folderStack.clear();
              });
            },
          ),

          const SizedBox(height: 16),

          if (_query.isNotEmpty)
            Expanded(
              child: ref
                  .watch(firestoreSearchProvider(_query))
                  .when(
                    loading: () => const LoadingStateView(),
                    error: (_, _) => const ErrorStateView(
                      message: 'No pudimos ejecutar la búsqueda.',
                    ),
                    data: (items) {
                      if (items.isEmpty) {
                        return const EmptyStateView(
                          title: 'Sin resultados',
                          message: 'Probá con otra palabra clave.',
                        );
                      }

                      return ListView.separated(
                        itemCount: items.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final result = items[index];
                          return SearchResultCard(
                            result: result,
                            onTap: () => context.goNamed(
                              AppRouteNames.documentDetail,
                              pathParameters: {'documentId': result.doc.id},
                            ),
                          );
                        },
                      );
                    },
                  ),
            )
          else
            Expanded(child: _buildListing(listing)),
        ],
      ),
    );
  }

  Widget _buildListing(AsyncValue<List<DocumentNode>> listing) {
    return listing.when(
      data: (items) {
        final currentUid = ref.watch(firebaseAuthStateProvider).valueOrNull?.uid;

        final filteredItems = _filterItems(items, currentUid);

        if (filteredItems.isEmpty) {
          return const EmptyStateView(
            title: 'Sin contenido',
            message: 'No hay documentos ni carpetas.',
          );
        }

        final sortedItems = _sortItems(filteredItems);

        Widget listView = ListView.separated(
          itemCount: sortedItems.length + (currentFolderId.isNotEmpty ? 1 : 0),
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            if (currentFolderId.isNotEmpty && index == 0) {
              return DragTarget<String>(
                onWillAcceptWithDetails: (_) => true,
                onAcceptWithDetails: (details) async {
                  try {
                    await ref
                        .read(documentsControllerProvider)
                        .move(
                          documentId: details.data,
                          folderId: '',
                          category: 'Documentación',
                        );
                  } catch (error) {
                    if (!context.mounted) return;
                    showAppError(context, error);
                    return;
                  }

                  if (!mounted) return;
                  setState(() {
                    _folderStack.clear();
                  });
                },
                builder: (context, candidateData, _) {
                  final isHovering = candidateData.isNotEmpty;

                  return Container(
                    decoration: BoxDecoration(
                      color: isHovering
                          ? Theme.of(
                              context,
                            ).colorScheme.primary.withValues(alpha: 0.12)
                          : Theme.of(context)
                                .colorScheme
                                .surfaceContainerHighest
                                .withValues(alpha: 0.3),
                      border: Border.all(
                        color: Theme.of(context).colorScheme.primary,
                        width: 2,
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: ListTile(
                      leading: const Icon(Icons.home),
                      title: const Text(
                        'Documentación',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: const Text('Carpeta raíz'),
                      onTap: () {
                        setState(() {
                          _folderStack.clear();
                        });
                      },
                    ),
                  );
                },
              );
            }

            final adjustedIndex = currentFolderId.isNotEmpty
                ? index - 1
                : index;

            final node = sortedItems[adjustedIndex];

            // ✅ TILE SIMPLIFICADO (CAMBIO CLAVE)
            return ExplorerTile(
              node: node,
              onTap: () => _openNode(context, node),
            );
          },
        );

        if (currentFolderId.isNotEmpty) {
          return Column(
            children: [
              DragTarget<DocumentNode>(
                onWillAcceptWithDetails: (details) {
                  return !details.data.isFolder;
                },
                onAcceptWithDetails: (details) async {
                  final dragged = details.data;

                  try {
                    await ref
                        .read(documentsControllerProvider)
                        .move(
                          documentId: dragged.id,
                          folderId: '',
                          category: 'Documentación',
                        );
                  } catch (error) {
                    if (!mounted) return;
                    showAppError(context, error);
                  }
                },

                builder: (context, candidateData, _) {
                  if (candidateData.isEmpty) {
                    return const SizedBox.shrink();
                  }

                  return Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: Theme.of(
                        context,
                      ).colorScheme.primary.withValues(alpha: 0.08),
                      border: Border.all(
                        color: Theme.of(context).colorScheme.primary,
                        width: 2,
                      ),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'Soltá acá para mover a la raíz',
                      textAlign: TextAlign.center,
                    ),
                  );
                },
              ),

              Expanded(child: listView),
            ],
          );
        }

        return listView;
      },
      error: (_, _) =>
          const ErrorStateView(message: 'No pudimos cargar el contenido.'),
      loading: () => const LoadingStateView(),
    );
  }

  Future<void> _showDeleteFolderDialog(BuildContext context) async {
    if (_folderStack.isEmpty) return;
    final folder = _folderStack.last;

    return showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Eliminar carpeta'),
          content: Text(
            '¿Eliminar la carpeta "${folder.name}"? Solo se puede borrar si está vacía.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancelar'),
            ),

            ElevatedButton(
              onPressed: () async {
                try {
                  await ref
                      .read(documentsControllerProvider)
                      .deleteFolder(folderId: folder.id);

                  if (!mounted) return;

                  setState(() {
                    _folderStack.removeLast();
                  });

                  if (!dialogContext.mounted) return;
                  Navigator.of(dialogContext).pop();
                } catch (error) {
                  if (!dialogContext.mounted) return;
                  showAppError(dialogContext, error);
                }
              },
              child: const Text('Eliminar'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _showRenameFolderDialog(
    BuildContext context,
    DocumentNode folder,
  ) async {
    final controller = TextEditingController(text: folder.name);

    return showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Renombrar carpeta'),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: const InputDecoration(hintText: 'Nuevo nombre'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () async {
                final newName = controller.text.trim();

                if (newName.isEmpty || newName == folder.name) {
                  Navigator.of(dialogContext).pop();
                  return;
                }

                try {
                  await ref
                      .read(documentsControllerProvider)
                      .renameFolder(folderId: folder.id, newName: newName);
                } catch (error) {
                  if (!dialogContext.mounted) return;
                  showAppError(dialogContext, error);
                  return;
                }

                if (_folderStack.isNotEmpty &&
                    _folderStack.last.id == folder.id) {
                  setState(() {
                    final current = _folderStack.last;

                    _folderStack[_folderStack.length - 1] = DocumentNode(
                      id: current.id,
                      name: newName,
                      isFolder: current.isFolder,
                      path: current.path,
                    );
                  });
                }

                if (!dialogContext.mounted) {
                  return;
                }

                Navigator.of(dialogContext).pop();
              },
              child: const Text('Guardar'),
            ),
          ],
        );
      },
    );
  }
}
