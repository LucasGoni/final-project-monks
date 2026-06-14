import 'package:flutter/material.dart';
import 'package:monk_doc/core/widgets/app_buttons.dart';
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

  @override
  Widget build(BuildContext context) {
    return PageHeader(
      title: title,
      action: SizedBox(
        width: 540,
        child: Row(
          children: [
            if (canManageFolder) ...[
              IconButton(
                tooltip: 'Renombrar carpeta',
                icon: const Icon(Icons.edit),
                onPressed: onRename,
              ),
              IconButton(
                tooltip: 'Eliminar carpeta vacía',
                icon: const Icon(Icons.delete_outline),
                onPressed: onDelete,
              ),
              const SizedBox(width: 12),
            ],

            if (showCreateFolder) ...[
              Expanded(
                child: AppSecondaryButton(
                  label: '+ Carpeta',
                  onPressed: onCreateFolder,
                ),
              ),
              if (showCreateDocument || showUploadMarkdown)
                const SizedBox(width: 12),
            ],

            if (showCreateDocument) ...[
              Expanded(
                child: AppPrimaryButton(
                  label: '+ Documento',
                  onPressed: onCreateDocument,
                ),
              ),
              if (showUploadMarkdown) const SizedBox(width: 12),
            ],

            if (showUploadMarkdown)
              Expanded(
                child: AppSecondaryButton(
                  label: 'Subir .md',
                  onPressed: onUploadMarkdown,
                ),
              ),
          ],
        ),
      ),
    );
  }
}