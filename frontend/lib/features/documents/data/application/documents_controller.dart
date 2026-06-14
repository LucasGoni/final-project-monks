import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monk_doc/shared/models/document_detail.dart';
import 'package:monk_doc/features/documents/data/services/documents_mutation_service.dart';

/// --------------------s-------------------------------------------------------
/// 🔹 PROVIDER DEL CONTROLLER
///
/// 👉 Esto permite usar el controller desde la UI:
/// ref.read(documentsControllerProvider)
/// ---------------------------------------------------------------------------
final documentsControllerProvider = Provider<DocumentsController>((ref) {
  return DocumentsController(ref);
});

/// ---------------------------------------------------------------------------
/// 🧠 DOCUMENTS CONTROLLER
///
/// RESPONSABILIDAD:
/// ✅ Ejecutar acciones (commands)
/// ✅ Llamar al service (Cloud Functions)
/// ✅ No mantener estado
/// ✅ No duplicar lógica de negocio
///
/// ❌ NO valida permisos → backend lo hace
/// ❌ NO maneja estado → providers lo hacen
///
/// ARQUITECTURA FINAL:
/// UI → Controller → Service → Firebase
/// ---------------------------------------------------------------------------
class DocumentsController {
  final Ref ref;

  DocumentsController(this.ref);

  /// -----------------------------------------------------------------------
  /// 🔹 Acceso al service real
  ///
  /// Este service ya contiene todas las llamadas a Cloud Functions.
  /// El controller NO sabe de Firebase directamente.
  /// -----------------------------------------------------------------------
  DocumentsMutationService get _service =>
      ref.read(documentsMutationServiceProvider);

  // -------------------------------------------------------------------------
  // 📄 CREATE DOCUMENT
  // -------------------------------------------------------------------------
  Future<DocumentDetail> create({
    required String name,
    String parentId = '',
    String category = 'Documentación',
  }) async {
    /// ✔️ Delegamos directamente al backend
    /// ❌ No validamos nada acá (no duplicar lógica)
    return await _service.createDocument(
      name: name,
      parentId: parentId,
      category: category,
    );
  }

  // -------------------------------------------------------------------------
  // 💾 SAVE DOCUMENT + UNLOCK
  // -------------------------------------------------------------------------
  Future<void> saveAndUnlock({
    required String documentId,
    required String markdown,
    required String category,
    required String parentId,
  }) async {
    /// ✔️ Guardado + releaseLock lo maneja la Cloud Function
    await _service.saveDocumentAndUnlock(
      documentId: documentId,
      markdown: markdown,
      category: category,
      parentId: parentId,
    );
  }

  // -------------------------------------------------------------------------
  // 💾 SAVE (SIN UNLOCK)
  // -------------------------------------------------------------------------
  Future<void> save({
    required String documentId,
    required String markdown,
    required String category,
    required String parentId,
  }) async {
    await _service.saveDocument(
      documentId: documentId,
      markdown: markdown,
      category: category,
      parentId: parentId,
    );
  }

  // -------------------------------------------------------------------------
  // 🔒 LOCK DOCUMENT
  // -------------------------------------------------------------------------
  Future<void> lock(String documentId) async {
    await _service.lockDocument(documentId: documentId);
  }

  // -------------------------------------------------------------------------
  // 🔓 UNLOCK DOCUMENT
  // -------------------------------------------------------------------------
  Future<void> unlock(String documentId) async {
    await _service.unlockDocument(documentId: documentId);
  }

  // -------------------------------------------------------------------------
  // 🗑️ DELETE DOCUMENT
  // -------------------------------------------------------------------------
  Future<void> delete(String documentId) async {
    await _service.deleteDocument(documentId);
  }

  // -------------------------------------------------------------------------
  // ♻️ RESTORE VERSION
  // -------------------------------------------------------------------------
  Future<void> restoreVersion({
    required String documentId,
    required String versionId,
  }) async {
    await _service.restoreDocumentVersion(
      documentId: documentId,
      versionId: versionId,
    );
  }

  // -------------------------------------------------------------------------
  // 📁 MOVE DOCUMENT
  // -------------------------------------------------------------------------
  Future<void> move({
    required String documentId,
    required String folderId,
    required String category,
  }) async {
    await _service.moveDocumentToFolder(
      documentId: documentId,
      folderId: folderId,
      category: category,
    );
  }

  // -------------------------------------------------------------------------
  // 📁 CREATE FOLDER
  // -------------------------------------------------------------------------
  Future<void> createFolder({
    required String name,
    required String parentId,
    String folderScope = 'personal',
  }) async {
    await _service.createFolder(
      name: name,
      parentId: parentId,
      folderScope: folderScope,
    );
  }

  // -------------------------------------------------------------------------
  // 📁 RENAME FOLDER
  // -------------------------------------------------------------------------
  Future<void> renameFolder({
    required String folderId,
    required String newName,
  }) async {
    await _service.renameFolder(
      folderId: folderId,
      newName: newName,
    );
  }

  // -------------------------------------------------------------------------
  // 📁 DELETE FOLDER
  // -------------------------------------------------------------------------
  Future<void> deleteFolder({
    required String folderId,
  }) async {
    await _service.deleteFolder(folderId: folderId);
  }
}