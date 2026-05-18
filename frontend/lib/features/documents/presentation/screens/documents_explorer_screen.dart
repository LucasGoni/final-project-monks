import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:monk_doc/core/router/app_route_names.dart';
import 'package:monk_doc/core/widgets/app_buttons.dart';
import 'package:monk_doc/core/widgets/app_feedback.dart';
import 'package:monk_doc/core/widgets/async_state_widgets.dart';
import 'package:monk_doc/core/widgets/page_container.dart';
import 'package:monk_doc/core/widgets/page_header.dart';
import 'package:monk_doc/shared/enums/ui_state_variant.dart';
import 'package:monk_doc/shared/models/document_node.dart';
import 'package:monk_doc/shared/providers/app_providers.dart';
import 'package:monk_doc/shared/providers/firestore_provider.dart';
import 'dart:convert';
import 'package:file_picker/file_picker.dart';

/// Explorador documental con carpetas + drag & drop + rename
class DocumentsExplorerScreen extends ConsumerStatefulWidget {
  const DocumentsExplorerScreen({
    required this.variant,
    super.key,
  });

  final UiStateVariant variant;

  @override
  ConsumerState<DocumentsExplorerScreen> createState() =>
      _DocumentsExplorerScreenState();
}

class _DocumentsExplorerScreenState
    extends ConsumerState<DocumentsExplorerScreen> {

/// Pila de carpetas (ruta completa)
final List<DocumentNode> _folderStack = [];

/// Carpeta actual ('' == raíz)
String get currentFolderId =>
    _folderStack.isEmpty ? '' : _folderStack.last.id;

String? get currentFolderName =>
    _folderStack.isEmpty ? null : _folderStack.last.name;



  @override
  Widget build(BuildContext context) {
    final listing = ref.watch(
      firestoreDocumentsByParentProvider(currentFolderId),
    );

    return PageContainer(
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      /// HEADER
      PageHeader(
  title: currentFolderName ?? 'Documentación',

  /// Breadcrumb
  titleWidget: Row(
    children: [
      DragTarget<DocumentNode>(
        onWillAcceptWithDetails: (details) {
          final dragged = details.data;
          return !dragged.isFolder &&
              currentFolderId.isNotEmpty;
        },
        onAcceptWithDetails: (details) async {
          final dragged = details.data;

          await ref
              .read(appSessionProvider.notifier)
              .moveDocumentToFolder(
                documentId: dragged.id,
                folderId: '',
              );

          if (!mounted) return;

          setState(() {
            _folderStack.clear();
          });
        },
        builder: (context, candidateData, _) {
          final isHovering = candidateData.isNotEmpty;

          return GestureDetector(
            onTap: () {
              setState(() {
                _folderStack.clear();
              });
            },
            child: Text(
              'Documentación',
              style: Theme.of(context)
                  .textTheme
                  .headlineMedium
                  ?.copyWith(
                    color: isHovering
                        ? Theme.of(context)
                            .colorScheme
                            .primary
                        : null,
                    decoration: isHovering
                        ? TextDecoration.underline
                        : null,
                  ),
            ),
          );
        },
      ),
    ],
  ),

  /// ACCIONES (⬅️ ESTO FALTABA)
  action: SizedBox(
    width: 540,
    child: Row(
      children: [
        // ✏️ Renombrar carpeta (solo si estamos dentro de una)
        if (currentFolderId.isNotEmpty &&
            currentFolderName != null) ...[
          IconButton(
            tooltip: 'Renombrar carpeta',
            icon: const Icon(Icons.edit),
            onPressed: () {
              _showRenameFolderDialog(
                context,
                _folderStack.last,
              );
            },
          ),
          const SizedBox(width: 12),
        ],

        // ➕ Nueva carpeta
        Expanded(
          child: AppSecondaryButton(
            label: '+ Carpeta',
            onPressed: () =>
                _showCreateFolderDialog(context),
          ),
        ),

        const SizedBox(width: 12),

        // ➕ Nuevo documento
        Expanded(
          child: AppPrimaryButton(
            label: '+ Documento',
            onPressed: () =>
                _showCreateDocumentDialog(context),
          ),
        ),

        const SizedBox(width: 12),

        // ⬆️ Subir archivo markdown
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

      const SizedBox(height: 16),

      /// LISTADO
      Expanded(
        child: _buildListing(listing),
      ),
    ],
  ),
);
  }
  /// ------------------------------------------------------------------
  /// Listado
  /// ------------------------------------------------------------------
  Widget _buildListing(
    AsyncValue<List<DocumentNode>> listing,
  ) {
    return listing.when(
      data: (items) {
        if (items.isEmpty) {
          return const EmptyStateView(
            title: 'Sin contenido',
            message:
                'No hay documentos ni carpetas.',
            child: true,//____________________________________________________________________________
          );
        }

        /// Carpetas primero
        final sortedItems = [...items];

        sortedItems.sort((a, b) {
          if (a.isFolder && !b.isFolder) {
            return -1;
          }

          if (!a.isFolder && b.isFolder) {
            return 1;
          }

          return a.name
              .toLowerCase()
              .compareTo(
                b.name.toLowerCase(),
              );
        });

  
Widget listView = ListView.separated(
  itemCount: sortedItems.length +
      (currentFolderId.isNotEmpty ? 1 : 0),
  separatorBuilder: (_, _) => const SizedBox(height: 12),
  itemBuilder: (context, index) {
    // ──────────────── CARPETA CONTENEDORA (PRIMER ITEM) ────────────────
   

if (currentFolderId.isNotEmpty && index == 0) {
  return DragTarget<String>(
    onWillAcceptWithDetails: (_) => true,
    onAcceptWithDetails: (details) async {
      await ref
          .read(appSessionProvider.notifier)
          .moveDocumentToFolder(
            documentId: details.data,
            folderId: '', // raíz
          );

      setState(() {
        _folderStack.clear(); // ✅ ir a raíz
      });
    },
    builder: (context, candidateData, _) {
      final isHovering = candidateData.isNotEmpty;

      return Container(
        decoration: BoxDecoration(
          color: isHovering
              ? Theme.of(context)
                  .colorScheme
                  .primary
                  .withOpacity(0.12)
              : Theme.of(context)
                  .colorScheme
                  .surfaceContainerHighest
                  .withOpacity(0.3),
          border: Border.all(
            color: Theme.of(context).colorScheme.primary,
            width: 2,
          ),
          borderRadius: BorderRadius.circular(10),
        ),
        child: ListTile(
          leading: const Icon(Icons.home), // raíz
          title: const Text(
            'Documentación',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          subtitle: const Text('Carpeta raíz'),
          onTap: () {
            setState(() {
              _folderStack.clear(); // ✅ ir a raíz
            });
          },
        ),
      );
    },
  );
}



    // ──────────────── ITEMS NORMALES ────────────────
    final adjustedIndex =
        currentFolderId.isNotEmpty ? index - 1 : index;

 
final node = sortedItems[adjustedIndex];
final currentUser = ref.read(appSessionProvider).currentUser;
final updatedAtText =
    (node.updatedAt ?? '').trim();

// ✅ 🔒 LIMPIAR LOCK EXPIRADO (ACÁ VA)
if (node.isLockExpired) {
  WidgetsBinding.instance.addPostFrameCallback((_) {
    ref.read(lockServiceProvider).releaseLockIfExpired(node);
  });
}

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


  onTap: () {
    if (node.isFolder) {
      setState(() {
        // ✅ apilamos la carpeta (soporta infinitos niveles)
        _folderStack.add(node);
      });
    } else {
  
if (node.isLockedValid &&
    node.lockedByUserId != currentUser.id) {

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          node.lockedByFullName != null
              ? 'En edición por ${node.lockedByFullName}'
              : 'Documento en edición',
        ),
      ),
    );
    return;
  }

  context.goNamed(
    AppRouteNames.documentDetail,
    pathParameters: {
      'documentId': node.id,
    },
  );
}
  },
);

    // 📄 Documento → Draggable
    if (!node.isFolder) {
      return Draggable<String>(
        data: node.id,
        feedback: Material(
          color: Colors.transparent,
          child: SizedBox(width: 280, child: tile),
        ),
        childWhenDragging:
            Opacity(opacity: 0.4, child: tile),
        child: tile,
      );
    }

    // 📁 Carpeta → DragTarget
    return DragTarget<String>(
      onWillAcceptWithDetails: (_) => true,
      onAcceptWithDetails: (details) async {
        await ref
            .read(appSessionProvider.notifier)
            .moveDocumentToFolder(
              documentId: details.data,
              folderId: node.id,
            );
      },
      builder: (context, candidateData, _) {
        return Container(
          decoration: BoxDecoration(
            border: candidateData.isNotEmpty
                ? Border.all(
                    color: Theme.of(context)
                        .colorScheme
                        .primary,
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


        /// Drag a raíz
        if (currentFolderId.isNotEmpty) {
          return Column(
            children: [
              DragTarget<DocumentNode>(
                onWillAcceptWithDetails:
                    (details) {
                  return !details.data.isFolder;
                },
                onAcceptWithDetails:
                    (details) async {
                  final dragged = details.data;

                  await ref
                      .read(
                        appSessionProvider.notifier,
                      )
                      .moveDocumentToFolder(
                        documentId: dragged.id,
                        folderId: '',
                      );
                },
                builder: (
                  context,
                  candidateData,
                  _,
                ) {
                  if (candidateData.isEmpty) {
                    return const SizedBox
                        .shrink();
                  }

                  return Container(
                    width: double.infinity,
                    padding:
                        const EdgeInsets.all(12),
                    margin:
                        const EdgeInsets.only(
                      bottom: 12,
                    ),
                    decoration: BoxDecoration(
                      color: Theme.of(context)
                          .colorScheme
                          .primary
                          .withOpacity(0.08),
                      border: Border.all(
                        color: Theme.of(context)
                            .colorScheme
                            .primary,
                        width: 2,
                      ),
                      borderRadius:
                          BorderRadius.circular(8),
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
      error: (_, _) => const ErrorStateView(
        message:
            'No pudimos cargar el contenido.',
      ),
      loading: () => const LoadingStateView(),
    );
  }


  /// ------------------------------------------------------------------
  /// Rename carpeta
  /// ------------------------------------------------------------------
  Future<void> _showRenameFolderDialog(
    BuildContext context,
    DocumentNode folder,
  ) async {
    final controller =
        TextEditingController(
      text: folder.name,
    );

    return showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text(
            'Renombrar carpeta',
          ),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration:
                const InputDecoration(
              hintText: 'Nuevo nombre',
            ),
          ),
      actions: [
  TextButton(
    onPressed: () =>
        Navigator.of(dialogContext).pop(),
    child: const Text('Cancelar'),
  ),
  ElevatedButton(
    onPressed: () async {
      final newName = controller.text.trim();

      if (newName.isEmpty || newName == folder.name) {
        Navigator.of(dialogContext).pop();
        return;
      }

      // ✅ 1. Actualiza en Firestore
      await ref
          .read(appSessionProvider.notifier)
          .renameFolder(
            folderId: folder.id,
            newName: newName,
          );

      // ✅ 2. Sincroniza el stack si la carpeta renombrada
      // es la carpeta actual
      if (_folderStack.isNotEmpty &&
          _folderStack.last.id == folder.id) {
        setState(() {
          final current = _folderStack.last;

          _folderStack[_folderStack.length - 1] =
              DocumentNode(
            id: current.id,
            name: newName,
            isFolder: current.isFolder,
            path: current.path,
            // agregá acá cualquier otro campo
            // que tenga DocumentNode en tu modelo
          );
        });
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

  /// ------------------------------------------------------------------
  /// Crear carpeta
  /// ------------------------------------------------------------------
  Future<void> _showCreateFolderDialog(
    BuildContext context,
  ) {
    final controller =
        TextEditingController();

    return showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return Dialog(
          child: Padding(
            padding:
                const EdgeInsets.all(24),
            child: Column(
              mainAxisSize:
                  MainAxisSize.min,
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  'Nueva carpeta',
                  style: Theme.of(context)
                      .textTheme
                      .headlineMedium,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: controller,
                  decoration:
                      const InputDecoration(
                    hintText:
                        'Nombre de la carpeta',
                  ),
                ),
                const SizedBox(height: 24),

                AppPrimaryButton(
                  label: 'Crear',
                  onPressed: () async {
                    final name =
                        controller.text
                            .trim();

                    if (name.isEmpty) {
                      return;
                    }

                    await ref
                        .read(
                          appSessionProvider
                              .notifier,
                        )
                        .createFolder(
                          name: name,
                          parentId:
                              currentFolderId,
                        );

                    Navigator.of(
                      dialogContext,
                    ).pop();
                  },
                ),

                const SizedBox(height: 12),

                AppSecondaryButton(
                  label: 'Cancelar',
                  onPressed: () =>
                      Navigator.of(
                        dialogContext,
                      ).pop(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }


  /// ------------------------------------------------------------------
  /// Crear documento
  /// ------------------------------------------------------------------
  Future<void>
      _showCreateDocumentDialog(
    BuildContext context,
  ) {
    final controller =
        TextEditingController();

    return showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return Dialog(
          child: Padding(
            padding:
                const EdgeInsets.all(24),
            child: Column(
              mainAxisSize:
                  MainAxisSize.min,
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  'Nuevo documento',
                  style: Theme.of(context)
                      .textTheme
                      .headlineMedium,
                ),
                const SizedBox(height: 12),

                TextField(
                  controller: controller,
                  decoration:
                      const InputDecoration(
                    hintText:
                        'Nombre del documento',
                  ),
                ),

                const SizedBox(height: 24),

                AppPrimaryButton(
                  label: 'Crear y abrir',
                  onPressed: () async {
                    final name = controller
                            .text
                            .trim()
                            .isEmpty
                        ? 'Nuevo documento'
                        : controller.text
                            .trim();

                    try {
                      final detail =
                          await ref
                              .read(
                                appSessionProvider
                                    .notifier,
                              )
                              .createDocument(
                                name,
                                parentId:
                                    currentFolderId,
                              );

                      Navigator.of(
                        dialogContext,
                      ).pop();

                      WidgetsBinding
                          .instance
                          .addPostFrameCallback(
                        (_) {
                          context.goNamed(
                            AppRouteNames
                                .documentEditor,
                            pathParameters: {
                              'documentId':
                                  detail.id,
                            },
                          );
                        },
                      );
                    } catch (_) {
                      showAppSnackBar(
                        dialogContext,
                        'No pudimos crear el documento.',
                      );
                    }
                  },
                ),

                const SizedBox(height: 12),

                AppSecondaryButton(
                  label: 'Cancelar',
                  onPressed: () =>
                      Navigator.of(
                        dialogContext,
                      ).pop(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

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
        showAppSnackBar(context, 'No pudimos leer el archivo.');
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
          );

      if (!context.mounted) return;

      context.goNamed(
        AppRouteNames.documentEditor,
        pathParameters: {'documentId': detail.id},
      );
    } catch (e) {
      if (!context.mounted) return;
      showAppSnackBar(context, 'Error al subir archivo Markdown.');
    }
  }
}
