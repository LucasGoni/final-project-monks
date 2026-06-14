import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monk_doc/shared/models/document_node.dart';

class ExplorerList extends ConsumerWidget {
  final List<DocumentNode> items;
  final String currentFolderId;
  final void Function(DocumentNode) onTap;

  const ExplorerList({
    required this.items,
    required this.currentFolderId,
    required this.onTap,
    super.key,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListView.separated(
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final node = items[index];

        return ListTile(
          leading: Icon(
            node.isFolder ? Icons.folder : Icons.description,
          ),
          title: Text(node.name),
          onTap: () => onTap(node),
        );
      },
    );
  }
}