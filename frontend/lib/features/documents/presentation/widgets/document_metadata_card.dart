import 'package:flutter/material.dart';
import 'package:monk_doc/core/widgets/app_card.dart';
import 'package:monk_doc/core/widgets/status_chip.dart';
import 'package:monk_doc/shared/models/document_detail.dart';

// Mostrar la información resumida del documento
// Estado, Categoria, Owner, Version, Ultima actualizacion
class DocumentMetadataCard extends StatelessWidget {
  const DocumentMetadataCard({
    required this.document,
    this.statusLabel,
    this.versionLabel,
    this.versionHelperText,
    super.key,
  });

  final DocumentDetail document;
  final String? statusLabel;
  final String? versionLabel;
  final String? versionHelperText;

  @override
  Widget build(BuildContext context) {
    final updatedDate = document.updatedAt.toDate();
    final updatedLabel =
        '${document.updatedBy} · ${updatedDate.day}/${updatedDate.month}/${updatedDate.year}';

    return AppCard(
      child: Wrap(
        spacing: 24,
        runSpacing: 16,
        children: <Widget>[
          _MetadataItem(
            label: 'Estado',
            valueWidget: StatusChip(statusLabel ?? document.status),
          ),
          _MetadataItem(label: 'Categoria', value: document.category),
          _MetadataItem(
            label: 'Owner',
            value: document.ownerName.isEmpty ? 'Sin owner' : document.ownerName,
          ),
          _MetadataItem(
            label: 'Version',
            value: versionLabel ?? document.versionLabel,
            helperText: versionHelperText,
          ),
          _MetadataItem(label: 'Ultima actualizacion', value: updatedLabel),
        ],
      ),
    );
  }
}

class _MetadataItem extends StatelessWidget {
  const _MetadataItem({
    required this.label,
    this.value,
    this.valueWidget,
    this.helperText,
  });

  final String label;
  final String? value;
  final Widget? valueWidget;
  final String? helperText;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 220,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 8),
          valueWidget ?? Text(value ?? '-'),
          if (helperText != null && helperText!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              helperText!,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ],
      ),
    );
  }
}
