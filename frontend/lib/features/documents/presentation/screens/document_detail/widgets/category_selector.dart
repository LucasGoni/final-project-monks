import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monk_doc/shared/models/document_node.dart';
import 'package:monk_doc/shared/providers/app_providers.dart';

class CategorySelector extends ConsumerWidget {
  final String selectedParentId;
  final String selectedCategory;
  final String originalParentId;
  final String originalCategory;
  final Function(String parentId, String category) onChanged;

  const CategorySelector({
    required this.selectedParentId,
    required this.selectedCategory,
    required this.originalParentId,
    required this.originalCategory,
    required this.onChanged,
    super.key,
  });

  List<DropdownMenuItem<String>> _buildItems(
    List<DocumentNode> folders,
  ) {
    final items = <DropdownMenuItem<String>>[
      DropdownMenuItem(
        value: '',
        child: Text(
          originalParentId.isEmpty && selectedCategory.isNotEmpty
              ? selectedCategory
              : 'Documentación',
          overflow: TextOverflow.ellipsis,
        ),
      ),
      ...folders.map(
        (folder) => DropdownMenuItem(
          value: folder.id,
          child: Text(folder.name, overflow: TextOverflow.ellipsis),
        ),
      ),
    ];

    final exists =
        items.any((item) => item.value == selectedParentId);

    if (!exists && selectedParentId.isNotEmpty) {
      items.add(
        DropdownMenuItem(
          value: selectedParentId,
          child: Text(selectedCategory),
        ),
      );
    }

    return items;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final foldersAsync = ref.watch(firestoreFoldersProvider);

    return foldersAsync.when(
      data: (folders) {
        final items = _buildItems(folders);

        final currentValue =
            items.any((i) => i.value == selectedParentId)
                ? selectedParentId
                : '';

        return SizedBox(
          width: 320,
          child: DropdownButtonFormField<String>(
            key: ValueKey(currentValue),
            initialValue: currentValue,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Categoría',
              border: OutlineInputBorder(),
            ),
            items: items,
            onChanged: (value) {
              if (value == null) return;

              if (value.isEmpty) {
                onChanged(
                  '',
                  originalParentId.isEmpty && originalCategory.isNotEmpty
                      ? originalCategory
                      : 'Documentación',
                );
                return;
              }

              final selectedFolder =
                  folders.firstWhere((f) => f.id == value);

              onChanged(selectedFolder.id, selectedFolder.name);
            },
          ),
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
    );
  }
}