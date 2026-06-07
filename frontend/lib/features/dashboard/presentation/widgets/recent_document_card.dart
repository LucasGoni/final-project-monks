import 'package:flutter/material.dart';
import 'package:monk_doc/features/dashboard/presentation/widgets/dashboard_action_card.dart';
import 'package:monk_doc/shared/models/dashboard_item.dart';
import 'package:monk_doc/shared/models/document_node.dart';

/// Reutiliza el card del dashboard para representar documentos recientes.
class RecentDocumentCard extends StatelessWidget {
  const RecentDocumentCard({
    required this.document,
    required this.onTap,
    super.key,
  });

  final DocumentNode document;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return DashboardActionCard(
      item: DashboardItem(
        id: document.id,
        title: document.name,
        description: document.isLockedValid && document.lockedByFullName != null
            ? '${document.updatedLabel}\n🔒 En edición por ${document.lockedByFullName}'
            : document.updatedLabel,
        iconKey: document.isLockedValid ? 'lock' : 'document',
      ),
      onTap: onTap,
    );
  }
}
