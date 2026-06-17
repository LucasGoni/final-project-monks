import 'package:flutter/material.dart';
import 'package:monk_doc/core/theme/app_colors.dart';
import 'package:monk_doc/core/widgets/page_header.dart';

class ExplorerHeader extends StatelessWidget {
  final String title;
  final bool canManageFolder;
  final bool showCreateFolder;
  final bool showCreateDocument;
  final bool showUploadMarkdown;

  final VoidCallback? onRename;
  final VoidCallback? onDelete;
  final VoidCallback? onCreateFolder;
  final VoidCallback? onCreateDocument;
  final VoidCallback? onUploadMarkdown;

  const ExplorerHeader({
    required this.title,
    required this.canManageFolder,
    required this.showCreateFolder,
    required this.showCreateDocument,
    required this.showUploadMarkdown,
    this.onRename,
    this.onDelete,
    this.onCreateFolder,
    this.onCreateDocument,
    this.onUploadMarkdown,
    super.key,
  });

  bool get _hasCreateActions =>
      showCreateFolder || showCreateDocument || showUploadMarkdown;

  @override
  Widget build(BuildContext context) {
    return PageHeader(
      title: title,
      action: Wrap(
        spacing: 8,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        alignment: WrapAlignment.end,
        children: [
          if (canManageFolder)
            IconButton(
              tooltip: 'Renombrar carpeta',
              icon: const Icon(Icons.edit),
              onPressed: onRename,
            ),
          if (canManageFolder)
            IconButton(
              tooltip: 'Eliminar carpeta vacia',
              icon: const Icon(Icons.delete_outline),
              onPressed: onDelete,
            ),
          if (_hasCreateActions) _ExplorerActionsMenu(this),
        ],
      ),
    );
  }
}

enum _ExplorerAction { createFolder, createDocument, uploadMarkdown }

class _ExplorerActionsMenu extends StatelessWidget {
  const _ExplorerActionsMenu(this.header);

  final ExplorerHeader header;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<_ExplorerAction>(
      tooltip: 'Acciones',
      onSelected: (value) {
        switch (value) {
          case _ExplorerAction.createFolder:
            header.onCreateFolder?.call();
          case _ExplorerAction.createDocument:
            header.onCreateDocument?.call();
          case _ExplorerAction.uploadMarkdown:
            header.onUploadMarkdown?.call();
        }
      },
      itemBuilder: (context) => [
        if (header.showCreateFolder)
          const PopupMenuItem<_ExplorerAction>(
            value: _ExplorerAction.createFolder,
            child: _ActionMenuItem(
              icon: Icons.create_new_folder_outlined,
              label: 'Crear carpeta',
            ),
          ),
        if (header.showCreateDocument)
          const PopupMenuItem<_ExplorerAction>(
            value: _ExplorerAction.createDocument,
            child: _ActionMenuItem(
              icon: Icons.note_add_outlined,
              label: 'Crear documento',
            ),
          ),
        if (header.showUploadMarkdown)
          const PopupMenuItem<_ExplorerAction>(
            value: _ExplorerAction.uploadMarkdown,
            child: _ActionMenuItem(
              icon: Icons.upload_file_outlined,
              label: 'Subir .md',
            ),
          ),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.primary,
          border: Border.all(color: AppColors.primary),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.add, size: 18, color: AppColors.heading),
            SizedBox(width: 8),
            Text(
              'Nuevo',
              style: TextStyle(
                color: AppColors.heading,
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(width: 8),
            Icon(Icons.arrow_drop_down, color: AppColors.heading),
          ],
        ),
      ),
    );
  }
}

class _ActionMenuItem extends StatelessWidget {
  const _ActionMenuItem({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [Icon(icon, size: 18), const SizedBox(width: 10), Text(label)],
    );
  }
}
