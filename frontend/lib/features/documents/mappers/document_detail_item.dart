import 'package:monk_doc/shared/models/document_detail.dart';
import 'package:monk_doc/shared/controllers/document_controller.dart';

class DocumentDetailItem {
  static DocumentDetailItem from(
    DocumentDetail doc,
    DocumentPermissions permissions,
  ) {
    final isLockedByOther = permissions.isLockedByOther;

    final showBanner = doc.isLockedValid;

    final lockMessage = isLockedByOther
        ? 'Documento en edición por '
          '${doc.lockedByFullName ?? 'otro usuario'}'
        : null;

    return DocumentDetailItem(
      title: doc.title,
      breadcrumb: '${doc.category} / ${doc.title}',
      showLockWarning: isLockedByOther,
      lockWarningText: lockMessage,
      showLockedBanner: showBanner,
      canEdit: permissions.canEdit,
      canUnlock: permissions.canUnlock,
      canSendToReview: permissions.canSubmitReview,
    );
  }

  DocumentDetailItem({
    required this.title,
    required this.breadcrumb,
    required this.showLockWarning,
    required this.lockWarningText,
    required this.showLockedBanner,
    required this.canEdit,
    required this.canUnlock,
    required this.canSendToReview,
  });

  final String title;
  final String breadcrumb;

  final bool showLockWarning;
  final String? lockWarningText;

  final bool showLockedBanner;

  final bool canEdit;
  final bool canUnlock;
  final bool canSendToReview;
}
