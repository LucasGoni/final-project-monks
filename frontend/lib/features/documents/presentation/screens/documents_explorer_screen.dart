import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:monk_doc/core/notifications/app_notifications.dart';
import 'package:monk_doc/core/router/app_route_names.dart';
import 'package:monk_doc/core/widgets/app_buttons.dart';
import 'package:monk_doc/core/widgets/async_state_widgets.dart';
import 'package:monk_doc/core/widgets/page_container.dart';
import 'package:monk_doc/core/widgets/page_header.dart';
import 'package:monk_doc/core/widgets/app_text_field.dart';
import 'package:monk_doc/features/search/presentation/widgets/search_result_card.dart';
import 'package:monk_doc/shared/enums/ui_state_variant.dart';
import 'package:monk_doc/shared/models/document_node.dart';
import 'package:monk_doc/shared/models/user_role.dart';
import 'package:monk_doc/shared/providers/app_providers.dart';
import 'dart:convert';
import 'package:file_picker/file_picker.dart';


// Explorar documentos //Crear documentos //Crear carpetas
//Mover documentos //Buscar documentos //Subir archivos Markdown

class DocumentsExplorerScreen extends ConsumerStatefulWidget {
  const DocumentsExplorerScreen({required this.variant, super.key});

  final UiStateVariant variant;

  @override
  ConsumerState<DocumentsExplorerScreen> createState() =>
      _DocumentsExplorerScreenState();
}

enum DocumentFilter { mine, shared } // Filtros para documentos propios y compartidos

class _DocumentsExplorerScreenState
    extends ConsumerState<DocumentsExplorerScreen> {
  DocumentFilter _filter = DocumentFilter.mine;
  String _query = '';

  final List<DocumentNode> _folderStack = []; // Representa la navegación por carpetas

  String get currentFolderId =>
      _folderStack.isEmpty ? '' : _folderStack.last.id;

  String? get currentFolderName =>
      _folderStack.isEmpty ? null : _folderStack.last.name;

  // Filtra qué mostrar, Mis doccs (cosas porpias), compartidos (cosas publicadas) 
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

  // Verifica si el usuario puede gestionar la carpeta actual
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

  // Libera el bloqueo si expiró
  void _releaseLockIfNeeded(DocumentNode node) {
    if (!node.isLockExpired) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(lockServiceProvider).releaseLockIfExpired(node);
    });
  }

  // Cuando el usuario hace click, si es carpeta entra a la carpeta, si es documento abre el documento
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
  // Construye la UI de la pantalla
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
          PageHeader(
            title: currentFolderName ?? 'Documentación',
            action: SizedBox(
              width: 540,
              child: Row(
                children: [
                  if (currentFolderId.isNotEmpty &&
                      currentFolderName != null &&
                      canManageFolder) ...[
                    IconButton(
                      tooltip: 'Renombrar carpeta',
                      icon: const Icon(Icons.edit),
                      onPressed: () {
                        _showRenameFolderDialog(context, _folderStack.last);
                      },
                    ),
                    IconButton(
                      tooltip: 'Eliminar carpeta vacía',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: listing.maybeWhen(
                        data: (items) => items.isEmpty
                            ? () => _showDeleteFolderDialog(context)
                            : null,
                        orElse: () => null,
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],

                  if (showCreateFolder) ...[
                    Expanded(
                      child: AppSecondaryButton(
                        label: '+ Carpeta',
                        onPressed: () => _showCreateFolderDialog(context),
                      ),
                    ),
                    if (showCreateDocument || showUploadMarkdown)
                      const SizedBox(width: 12),
                  ],

                  if (showCreateDocument) ...[
                    Expanded(
                      child: AppPrimaryButton(
                        label: '+ Documento',
                        onPressed: () => _showCreateDocumentDialog(context),
                      ),
                    ),
                    if (showUploadMarkdown) const SizedBox(width: 12),
                  ],

                  if (showUploadMarkdown)
                    Expanded(
                      child: AppSecondaryButton(
                        label: 'Subir .md',
                        onPressed: () => _uploadMarkdownFile(context),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: AppTextField(
              hintText: 'Buscar documentación...',
              onChanged: (value) {
                setState(() => _query = value.toLowerCase().trim());
              },
            ),
          ),

          Row(
            children: [
              Tooltip(
                message: 'Documentos propios aprobados o en borrador.',
                child: ChoiceChip(
                  label: const Text('Mis documentos'),
                  selected: _filter == DocumentFilter.mine,
                  onSelected: (_) {
                    setState(() {
                      _filter = DocumentFilter.mine;
                      _folderStack.clear();
                    });
                  },
                ),
              ),
              const SizedBox(width: 8),
              Tooltip(
                message: 'Documentos aprobados del equipo.',
                child: ChoiceChip(
                  label: const Text('Compartidos'),
                  selected: _filter == DocumentFilter.shared,
                  onSelected: (_) {
                    setState(() {
                      _filter = DocumentFilter.shared;
                      _folderStack.clear();
                    });
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          if (_query.isNotEmpty)
            Expanded(
              child: ref.watch(firestoreSearchProvider(_query)).when(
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

  // Muestra la lista de documentos y carpetas
  Widget _buildListing(AsyncValue<List<DocumentNode>> listing) {
    return listing.when(
      data: (items) {
        final currentUid = ref.read(firebaseAuthProvider).currentUser?.uid;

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
                  await ref
                      .read(appSessionProvider.notifier)
                      .moveDocumentToFolder(
                        documentId: details.data,
                        folderId: '',
                        category: 'Documentación',
                      );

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
            final updatedAtText = (node.updatedAt ?? '').trim();

            _releaseLockIfNeeded(node);

            Widget tile = ListTile(
              leading: Icon(
                node.isFolder ? Icons.folder : Icons.description,
                color: node.isFolder
                    ? Theme.of(context).colorScheme.primary
                    : Theme.of(context).iconTheme.color,
              ),
              title: Text(node.name),

              subtitle: updatedAtText.isNotEmpty
                  ? Text('Actualizado $updatedAtText')
                  : null,

              trailing: (!node.isFolder && node.isLockedValid)
                  ? Tooltip(
                      message: node.lockedByFullName != null
                          ? 'En edición por ${node.lockedByFullName}'
                          : 'Documento en edición',
                      child: const Icon(
                        Icons.lock,
                        color: Colors.orange,
                        size: 18,
                      ),
                    )
                  : null,

              onTap: () => _openNode(context, node),
            );

            if (!node.isFolder) {
              return Draggable<String>(
                data: node.id,
                feedback: Material(
                  color: Colors.transparent,
                  child: SizedBox(width: 280, child: tile),
                ),
                childWhenDragging: Opacity(opacity: 0.4, child: tile),
                child: tile,
              );
            }

            return DragTarget<String>( // permite arrastrar y soltar documentos en carpetas
              onWillAcceptWithDetails: (_) => true,
              onAcceptWithDetails: (details) async {
                await ref
                    .read(appSessionProvider.notifier)
                    .moveDocumentToFolder(
                      documentId: details.data,
                      folderId: node.id,
                      category: node.name,
                    );
              },
              builder: (context, candidateData, _) {
                return Container(
                  decoration: BoxDecoration(
                    border: candidateData.isNotEmpty
                        ? Border.all(
                            color: Theme.of(context).colorScheme.primary,
                            width: 2,
                          )
                        : null,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: tile,
                );
              },
            );
          },
        );

        if (currentFolderId.isNotEmpty) {
          return Column(
            children: [
              DragTarget<DocumentNode>( // permite arrastrar y soltar carpetas en la raíz
                onWillAcceptWithDetails: (details) {
                  return !details.data.isFolder;
                },
                onAcceptWithDetails: (details) async {
                  final dragged = details.data;

                  await ref
                      .read(appSessionProvider.notifier)
                      .moveDocumentToFolder(
                        documentId: dragged.id,
                        folderId: '',
                        category: 'Documentación',
                      );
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

  // Muestra una ventana de confirmación antes de eliminar una carpeta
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
                      .read(appSessionProvider.notifier)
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

  // Muestra una ventana de confirmación antes de renombrar una carpeta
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

                await ref
                    .read(appSessionProvider.notifier)
                    .renameFolder(folderId: folder.id, newName: newName);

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

  // Muestra una ventana de creación de carpeta
  Future<void> _showCreateFolderDialog(BuildContext context) {
    final controller = TextEditingController();

    return showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return Dialog(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Nueva carpeta',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: controller,
                  decoration: const InputDecoration(
                    hintText: 'Nombre de la carpeta',
                  ),
                ),
                const SizedBox(height: 24),

                AppPrimaryButton(
                  label: 'Crear',
                  onPressed: () async {
                    final name = controller.text.trim();

                    if (name.isEmpty) {
                      return;
                    }

                    await ref
                        .read(appSessionProvider.notifier)
                        .createFolder(
                          name: name,
                          parentId: currentFolderId,
                          folderScope: _filter == DocumentFilter.shared
                              ? 'shared'
                              : 'personal',
                        );

                    if (!dialogContext.mounted) {
                      return;
                    }

                    Navigator.of(dialogContext).pop();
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

  // Muestra una ventana de creación de documento
  Future<void> _showCreateDocumentDialog(BuildContext context) {
    final controller = TextEditingController();

    return showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return Dialog(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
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

                    try {
                      final detail = await ref
                          .read(appSessionProvider.notifier)
                          .createDocument(
                            name,
                            parentId: currentFolderId,
                            category: currentFolderName ?? 'Documentación',
                          );

                      if (!dialogContext.mounted || !context.mounted) {
                        return;
                      }

                      Navigator.of(dialogContext).pop();

                      context.goNamed(
                        AppRouteNames.documentDetail,
                        pathParameters: {'documentId': detail.id},
                        queryParameters: {'edit': 'true'},
                      );
                    } catch (error) {
                      if (!dialogContext.mounted) {
                        return;
                      }

                      showAppError(dialogContext, error);
                    }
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

  // Muestra una ventana de subida de archivo Markdown
  Future<void> _uploadMarkdownFile(BuildContext context) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['md'],
        withData: true,
      );

      if (result == null || result.files.isEmpty) return;

      final file = result.files.first;

      if (file.bytes == null) {
        if (!context.mounted) return;
        showAppErrorMessage(context, 'No pudimos leer el archivo.');
        return;
      }

      final markdown = utf8.decode(file.bytes!);
      final fileName = file.name.endsWith('.md')
          ? file.name.substring(0, file.name.length - 3)
          : file.name;

      final detail = await ref
          .read(appSessionProvider.notifier)
          .createDocumentFromMarkdownFile(
            name: fileName,
            markdownContent: markdown,
            category: currentFolderName ?? 'Documentación',
            parentId: currentFolderId,
          );

      if (!context.mounted) return;

      context.goNamed(
        AppRouteNames.documentDetail,
        pathParameters: {'documentId': detail.id},
        queryParameters: {'edit': 'true'},
      );
    } catch (e) {
      if (!context.mounted) return;
      showAppError(context, e);
    }
  }
}
