import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monk_doc/shared/models/document_detail.dart';
import 'package:monk_doc/shared/providers/firebase_client_providers.dart';

class DocumentsMutationService {
  DocumentsMutationService(this._firestore, this._functions);

  final FirebaseFirestore _firestore;
  final FirebaseFunctions _functions;

  /// ✅ NORMALIZACIÓN (🔥 CLAVE)
  String _normalize(String text) {
    return text
        .trim()
        .replaceAll('\r\n', '\n')
        .replaceAll(RegExp(r'\n{3,}'), '\n\n');
  }

  /// ✅ SAVE + UNLOCK (usa misma CF unificada)
  Future<void> saveDocumentAndUnlock({
    required String documentId,
    required String markdown,
    String? category,
    String? parentId,
  }) async {
    final callable = _functions.httpsCallable('saveDocument');

    final payload = <String, dynamic>{
      'documentId': documentId,
      'markdown': _normalize(markdown), // ✅ normalizado
      'releaseLock': true,
    };

    if (category != null) {
      payload['category'] = category;
    }

    if (parentId != null) {
      payload['parentId'] = parentId;
    }

    await callable.call(payload);
  }

  /// ✅ SAVE SIN UNLOCK
  Future<void> saveDocument({
    required String documentId,
    required String markdown,
    String? category,
    String? parentId,
  }) async {
    final callable = _functions.httpsCallable('saveDocument');

    final payload = <String, dynamic>{
      'documentId': documentId,
      'markdown': _normalize(markdown), // ✅ normalizado
      'releaseLock': false,
    };

    if (category != null) {
      payload['category'] = category;
    }

    if (parentId != null) {
      payload['parentId'] = parentId;
    }

    await callable.call(payload);
  }

  /// 🔓 unlock manual
  Future<void> unlockDocument({required String documentId}) async {
    await _functions.httpsCallable('unlockDocument').call({
      'documentId': documentId,
    });
  }

  /// 🔒 lock manual
  Future<void> lockDocument({required String documentId}) async {
    await _functions.httpsCallable('lockDocument').call({
      'documentId': documentId,
    });
  }

  /// 🗑️ delete
  Future<void> deleteDocument(String documentId) async {
    await _functions.httpsCallable('deleteDocument').call({
      'documentId': documentId,
    });
  }

  /// ♻️ restore version
  Future<void> restoreDocumentVersion({
    required String documentId,
    required String versionId,
  }) async {
    await _functions.httpsCallable('restoreDocumentVersion').call({
      'documentId': documentId,
      'versionId': versionId,
    });
  }

  /// 📁 move
  Future<void> moveDocumentToFolder({
    required String documentId,
    required String folderId,
    required String category,
  }) async {
    await _firestore.collection('documents').doc(documentId).update({
      'parentId': folderId,
      'category': category,
    });
  }

  /// 📁 create folder
  Future<void> createFolder({
    required String name,
    required String parentId,
    required String createdByUid,
  }) async {
    await _firestore.collection('documents').add({
      'title': name,
      'isFolder': true,
      'parentId': parentId,
      'isDeleted': false,
      'createdBy': createdByUid,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// ✏️ rename folder
  Future<void> renameFolder({
    required String folderId,
    required String newName,
  }) async {
    await _firestore.collection('documents').doc(folderId).update({
      'title': newName,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// 📄 create document
  Future<DocumentDetail> createDocument({
    required String name,
    required String ownerId,
    required String ownerName,
    String parentId = '',
    String category = 'Documentación',
  }) async {
    final now = Timestamp.now();
    final docRef = _firestore.collection('documents').doc();
    const initialVersionLabel = 'v0.0';

    final initialContent = '# $name\n\nEmpezá a escribir acá.';

    final detail = DocumentDetail(
      id: docRef.id,
      title: name,
      category: category,
      parentId: parentId,
      markdownContent: initialContent,
      versionLabel: initialVersionLabel,
      createdAt: now,
      createdBy: ownerName,
      updatedAt: now,
      updatedBy: ownerName,
      status: 'Borrador',
      ownerId: ownerId,
      ownerName: ownerName,
    );

    final initialVersionRef = docRef.collection('versions').doc();
    final batch = _firestore.batch();

    batch.set(docRef, {
      ...detail.toFirestore(),
      'versionNumber': 0,
      'versionLabel': initialVersionLabel,
      'currentVersionId': initialVersionRef.id,
      'publishedVersionId': null,
      'isLocked': false,
      'lockedByUserId': null,
      'lockedByFullName': null,
      'lockedAt': null,
      'createdByUid': ownerId,
      'updatedByUid': ownerId,
      'isDeleted': false,
    });

    batch.set(initialVersionRef, {
      'id': initialVersionRef.id,
      'versionNumber': 0,
      'versionLabel': initialVersionLabel,
      'markdownContent': initialContent,
      'author': ownerName,
      'authorUid': ownerId,
      'baseVersionId': null,
      'createdAt': now,
    });

    await batch.commit();
    return detail;
  }

  /// 📄 create desde markdown file
  Future<DocumentDetail> createDocumentFromMarkdownFile({
    required String name,
    required String markdownContent,
    required String ownerId,
    required String ownerName,
    String parentId = '',
    String category = 'Guías',
  }) async {
    final now = Timestamp.now();
    final docRef = _firestore.collection('documents').doc();
    const initialVersionLabel = 'v0.0';

    final normalizedContent = _normalize(markdownContent);

    final detail = DocumentDetail(
      id: docRef.id,
      title: name,
      category: category,
      parentId: parentId,
      markdownContent: normalizedContent,
      versionLabel: initialVersionLabel,
      createdAt: now,
      createdBy: ownerName,
      updatedAt: now,
      updatedBy: ownerName,
      status: 'Borrador',
      ownerId: ownerId,
      ownerName: ownerName,
    );

    final initialVersionRef = docRef.collection('versions').doc();
    final batch = _firestore.batch();

    batch.set(docRef, {
      ...detail.toFirestore(),
      'versionNumber': 0,
      'versionLabel': initialVersionLabel,
      'currentVersionId': initialVersionRef.id,
      'publishedVersionId': null,
      'isLocked': false,
      'lockedByUserId': null,
      'lockedByFullName': null,
      'lockedAt': null,
      'createdByUid': ownerId,
      'updatedByUid': ownerId,
      'isDeleted': false,
    });

    batch.set(initialVersionRef, {
      'id': initialVersionRef.id,
      'versionNumber': 0,
      'versionLabel': initialVersionLabel,
      'markdownContent': normalizedContent,
      'author': ownerName,
      'authorUid': ownerId,
      'baseVersionId': null,
      'createdAt': now,
    });

    await batch.commit();
    return detail;
  }
}

final documentsMutationServiceProvider =
    Provider<DocumentsMutationService>((ref) {
  return DocumentsMutationService(
    ref.read(firebaseFirestoreProvider),
    ref.read(firebaseFunctionsProvider),
  );
});