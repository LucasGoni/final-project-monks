import 'package:monk_doc/shared/models/document_node.dart';
import 'package:monk_doc/shared/models/dashboard_item.dart';

class DashboardDocumentItem {
  static DashboardItem fromNode(DocumentNode doc) {
    final isLocked = doc.isLockedValid;

    String description = doc.updatedLabel;

    if (doc.isLockedValid && doc.lockedByFullName != null) {
      description =
          '${doc.updatedLabel}\n🔒 En edición por ${doc.lockedByFullName}';
    }

    return DashboardItem(
      id: doc.id,
      title: doc.name,
      description: description,
      iconKey: isLocked ? 'lock' : 'document',
    );
  }
}