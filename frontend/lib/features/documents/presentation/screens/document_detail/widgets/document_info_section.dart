import 'package:flutter/material.dart';
import 'package:monk_doc/features/documents/presentation/widgets/document_metadata_card.dart';
import 'package:monk_doc/shared/models/document_detail.dart';

class DocumentInfoSection extends StatelessWidget {
  final DocumentDetail document;
  final bool show;
  final VoidCallback onToggle;
  final Widget categorySelector;

  const DocumentInfoSection({
    required this.document,
    required this.show,
    required this.onToggle,
    required this.categorySelector,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        OutlinedButton.icon(
          onPressed: onToggle,
          icon: Icon(show ? Icons.expand_less : Icons.expand_more),
          label: Text(
            show ? 'Ocultar información' : 'Mostrar información',
          ),
        ),

        if (show) ...[
          const SizedBox(height: 12),

          DocumentMetadataCard(
            document: document,
            statusLabel: document.editorStatusLabel,
          ),

          const SizedBox(height: 12),

          categorySelector,
        ],
      ],
    );
  }
}