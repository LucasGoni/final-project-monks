import 'package:flutter/material.dart';
import 'package:monk_doc/core/theme/app_colors.dart';
import 'package:monk_doc/core/widgets/app_card.dart';
import 'package:monk_doc/shared/models/document_node.dart';

/// Renderiza el panel izquierdo del explorador documental.
class DocumentTreePanel extends StatelessWidget {
  const DocumentTreePanel({
    required this.tree,
    required this.onCreateFolder,
    super.key,
  });

  final List<DocumentNode> tree;
  final VoidCallback onCreateFolder;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text('MonkDoc'),
          const SizedBox(height: 20),
          const Text('Mi espacio'),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(999),
            ),
            child: const Text('Todas las carpetas'),
          ),
          const SizedBox(height: 12),
          const Text('Favoritos'),
          const SizedBox(height: 8),
          const Text('Compartidos'),
          const SizedBox(height: 8),
          const Text('Papelera'),
          const SizedBox(height: 22),
          const Text('CARPETAS'),
          const SizedBox(height: 12),
          ...tree.map(_buildNode),
          const SizedBox(height: 16),
          TextButton(
            onPressed: onCreateFolder,
            child: const Text('+ Nueva carpeta'),
          ),
        ],
      ),
    );
  }

  /// Resuelve un nodo de carpeta del árbol lateral.
  Widget _buildNode(DocumentNode node) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.border),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Text(node.name),
          ),
          if (node.children.isNotEmpty)
            ...node.children.map(
              (child) => Padding(
                padding: const EdgeInsets.only(left: 20, top: 10),
                child: Text('▸ ${child.name}'),
              ),
            ),
        ],
      ),
    );
  }
}
