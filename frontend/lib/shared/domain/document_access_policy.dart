import 'package:monk_doc/shared/models/app_user.dart';
import 'package:monk_doc/shared/models/document_detail.dart';
import 'package:monk_doc/shared/models/user_role.dart';

/// Encapsula reglas puras de acceso sobre documentos.
///
/// Mantener estas decisiones fuera de las pantallas ayuda a que la UI solo
/// renderice y dispare acciones, sin repetir reglas de negocio.
class DocumentAccessPolicy {
  const DocumentAccessPolicy();

  bool canEditNow(DocumentDetail document, AppUser user) {
    final canEdit = user.role.canEditDocuments || user.id == document.ownerId;
    final notLocked = !document.isLockedValid || document.lockedByUserId == user.id;
    return canEdit && notLocked;
  }

  bool canUnlockDocument(DocumentDetail document, AppUser user) {
    final isOwner = document.lockedByUserId == user.id;
    final isAdmin = user.role.isAdminRole;
    return document.isLockedValid && (isOwner || isAdmin);
  }

  bool canSubmitReview(DocumentDetail document, AppUser user) {
    return user.role.canEditDocuments || user.id == document.ownerId;
  }

  bool isLockedByOther(DocumentDetail document, AppUser user) {
    return document.isLockedValid && document.lockedByUserId != user.id;
  }
}
