import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monk_doc/shared/models/document_detail.dart';
import 'package:monk_doc/shared/models/document_node.dart';
import 'package:monk_doc/shared/providers/app_providers.dart';
import 'package:monk_doc/shared/providers/firestore_provider.dart';
import '../providers/lock_service.dart';

/// =====================================================
/// ✅ MODELOS AUXILIARES
/// =====================================================

class EditorAccessState {
  final bool canEdit;
  final String? message;

  const EditorAccessState({
    required this.canEdit,
    this.message,
  });
}

class DocumentPermissions {
  final bool canEdit;
  final bool canUnlock;
  final bool isLockedByOther;
  final bool canSubmitReview;

  const DocumentPermissions({
    required this.canEdit,
    required this.canUnlock,
    required this.isLockedByOther,
     required this.canSubmitReview
  });
}

/// 👉 NUEVO: ViewModel para UI (clave para limpiar pantallas)
class DocumentViewData {
  final bool isLocked;
  final String? lockMessage;
  final String updatedText;

  const DocumentViewData({
    required this.isLocked,
    required this.updatedText,
    this.lockMessage,
  });
}

/// =====================================================
/// ✅ CONTROLLER
/// =====================================================

class DocumentController {
  DocumentController(this.ref);

  final Ref ref;
////////////////////////////////////////////////////////////////////////////////
/// -----------------------------------------------------
///  Caso de uso: crear documento a partir de archivo markdown (ejemplo de función con retorno)
  Future<DocumentDetail> createDocumentFromMarkdownFile({
  required String name,
  required String markdownContent,
}) async {
  return await ref
      .read(appSessionProvider.notifier)
      .createDocumentFromMarkdownFile(
        name: name,
        markdownContent: markdownContent,
      );
}

//////////////////////////////////////////////////////////////////////////////////
///Caso de uso: crear carpeta (ejemplo de función sin retorno)
///CREATE FOLDER
Future<void> createFolder({
  required String name,
  required String parentId,
}) async {
  await ref
      .read(appSessionProvider.notifier)
      .createFolder(
        name: name,
        parentId: parentId,
      );
}

///------------------------------------------------------
  /// -----------------------------------------------------
  /// 🔥 CASO DE USO: abrir documento para edición
  /// -----------------------------------------------------
  Future<EditorAccessState> openDocumentForEdit(
    String documentId,
  ) async {
    try {
      final doc = await ref.read(
        firestoreDocumentDetailProvider(documentId).future,
      );

      final currentUser =
          ref.read(appSessionProvider).currentUser;

      if (doc.isLockedValid &&
          doc.lockedByUserId != currentUser.id) {
        return EditorAccessState(
          canEdit: false,
          message: doc.lockedByFullName != null
              ? 'Documento en edición por ${doc.lockedByFullName}'
              : 'Documento en edición',
        );
      }

      try {
        await ref.read(appSessionProvider.notifier).lockDocument(
              documentId: doc.id,
            );
      } catch (_) {
        return const EditorAccessState(
          canEdit: false,
          message: 'No se pudo obtener el lock',
        );
      }

      return const EditorAccessState(canEdit: true);
    } catch (_) {
      return const EditorAccessState(
        canEdit: false,
        message: 'No pudimos abrir el documento',
      );
    }
  }

  /// -----------------------------------------------------
  /// 💾 CASO DE USO: guardar documento
  /// -----------------------------------------------------
  Future<void> saveDocument({
    required String documentId,
    required String content,
  }) async {
    final doc = await ref.read(
      firestoreDocumentDetailProvider(documentId).future,
    );

    final currentUser =
        ref.read(appSessionProvider).currentUser;

    if (doc.isLockedValid &&
        doc.lockedByUserId != currentUser.id) {
      throw Exception('Documento bloqueado');
    }

    await ref.read(appSessionProvider.notifier).saveDocumentAndUnlock(
          documentId: documentId,
          markdown: content,
        );
  }
////////////Metodo nuevo para obtener permisos de un documento (ejemplo de función que devuelve un modelo auxiliar)
DocumentPermissions getPermissions(DocumentDetail doc) {
  final session = ref.read(appSessionProvider);
  final user = session.currentUser;

  final isLockedByOther =
      doc.isLockedValid && doc.lockedByUserId != user.id;

  final canSubmitReview =
      ref
          .read(appSessionProvider.notifier)
          .canSubmitReview(doc);

  return DocumentPermissions(
    canEdit: !isLockedByOther,
    canUnlock: doc.lockedByUserId == user.id,
    isLockedByOther: isLockedByOther,
    canSubmitReview: canSubmitReview,
  );
}
  /// -----------------------------------------------------
  /// ✅ 🧠 MAPEO UI (CLAVE PARA LIMPIAR PANTALLAS)
  /// -----------------------------------------------------
DocumentViewData mapToView(DocumentDetail doc) {
  final isLocked = doc.isLockedValid;

  String? lockMessage;

  if (doc.isLockedValid && doc.lockedByFullName != null) {
    lockMessage = 'En edición por ${doc.lockedByFullName}';
  } else if (doc.isLockedValid) {
    lockMessage = 'Documento en edición';
  }

  return DocumentViewData(
    isLocked: isLocked,
    updatedText: _buildUpdatedLabel(doc),
    lockMessage: lockMessage,
  );
}
/// -----------------------------------------------------
/// ✅ 🧠 FUNCIONES AUXILIARES DE FORMATEO (CLAVE PARA LIMPIAR PANTALLAS)
  String _buildUpdatedLabel(DocumentDetail doc) {
  // ✅ Si ya tenés campo tipo timestamp → usalo
  // ignore: unnecessary_null_comparison
  if (doc.updatedAt != null) {
    final date = doc.updatedAt!.toDate();

    // Formato simple (no romper nada)
    return '${date.day}/${date.month}/${date.year}';
  }

  // ignore: dead_code
  return 'Sin fecha';
}

  /// -----------------------------------------------------
  /// ⚠️ EXPIRACIÓN DE LOCK (TEMPORAL)
  /// -----------------------------------------------------
  void checkExpiredLock(DocumentNode node) {
    if (node.isLockExpired) {
      ref
          .read(lockServiceProvider)
          .releaseLockIfExpired(node);
    }
  }

  /// -----------------------------------------------------
  /// ✅ ACCIONES CENTRALIZADAS (ANTI-ACOPLAMIENTO)
  /// -----------------------------------------------------

  Future<void> deleteDocument(String documentId) async {
    await ref
        .read(appSessionProvider.notifier)
        .tryDeleteDocument(documentId);
  }

  Future<void> moveDocument({
    required String documentId,
    required String folderId,
  }) async {
    await ref
        .read(appSessionProvider.notifier)
        .moveDocumentToFolder(
          documentId: documentId,
          folderId: folderId,
        );
  }

  Future<void> renameFolder({
    required String folderId,
    required String newName,
  }) async {
    await ref
        .read(appSessionProvider.notifier)
        .renameFolder(
          folderId: folderId,
          newName: newName,
        );
  }

  Future<DocumentDetail> createDocument({
    required String name,
    required String parentId,
  }) async {
    return await ref
        .read(appSessionProvider.notifier)
        .createDocument(
          name,
          parentId: parentId,
        );
  }

  Future<void> sendToReview(DocumentDetail doc) async {
    await ref
        .read(appSessionProvider.notifier)
        .trySendDocumentToReview(doc);
  }

  Future<void> unlockDocument(DocumentDetail doc) async {
    await ref
        .read(appSessionProvider.notifier)
        .tryUnlockDocument(doc);
  }
}



/// =====================================================
/// ✅ PROVIDER
/// =====================================================

final documentControllerProvider =
    Provider<DocumentController>((ref) {
  return DocumentController(ref);
});