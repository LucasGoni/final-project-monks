import 'package:flutter/material.dart';
import 'package:monk_doc/core/constants/app_breakpoints.dart';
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
      action: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < AppBreakpoints.desktop;
          final actionButtons = <Widget>[
            if (showCreateFolder)
              _ActionButtonSlot(
                compact: compact,
                child: AppSecondaryButton(
                  label: '+ Carpeta',
                  onPressed: onCreateFolder,
                ),
              ),
            if (showCreateDocument)
              _ActionButtonSlot(
                compact: compact,
                child: AppPrimaryButton(
                  label: '+ Documento',
                  onPressed: onCreateDocument,
                ),
              ),
            if (showUploadMarkdown)
              _ActionButtonSlot(
                compact: compact,
                child: AppSecondaryButton(
                  label: 'Subir .md',
                  onPressed: onUploadMarkdown,
                ),
              ),
          ];

          if (compact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (canManageFolder)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        IconButton(
                          tooltip: 'Renombrar carpeta',
                          icon: const Icon(Icons.edit),
                          onPressed: onRename,
                        ),
                        IconButton(
                          tooltip: 'Eliminar carpeta vacia',
                          icon: const Icon(Icons.delete_outline),
                          onPressed: onDelete,
                        ),
                      ],
                    ),
                  ),
                if (canManageFolder && actionButtons.isNotEmpty)
                  const SizedBox(height: 12),
                ...actionButtons,
              ],
            );
          }

          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (canManageFolder) ...[
                IconButton(
                  tooltip: 'Renombrar carpeta',
                  icon: const Icon(Icons.edit),
                  onPressed: onRename,
                ),
                IconButton(
                  tooltip: 'Eliminar carpeta vacia',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: onDelete,
                ),
                if (actionButtons.isNotEmpty) const SizedBox(width: 12),
              ],
              ..._withHorizontalSpacing(actionButtons),
            ],
          );
        },
      ),
    );
  }
}

class _ActionButtonSlot extends StatelessWidget {
  const _ActionButtonSlot({required this.child, required this.compact});

  final Widget child;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return Padding(padding: const EdgeInsets.only(bottom: 12), child: child);
    }

    return SizedBox(width: 160, child: child);
  }
}

List<Widget> _withHorizontalSpacing(List<Widget> children) {
  if (children.isEmpty) {
    return children;
  }

  final spaced = <Widget>[];
  for (var index = 0; index < children.length; index++) {
    if (index > 0) {
      spaced.add(const SizedBox(width: 12));
    }
    spaced.add(children[index]);
  }
  return spaced;
}
