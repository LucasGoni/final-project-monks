import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monk_doc/shared/models/document_detail.dart';
import 'package:monk_doc/shared/providers/firebase_client_providers.dart';

class DocumentsMutationService {
  DocumentsMutationService(this._firestore, this._functions);

  final FirebaseFirestore _firestore;
  final FirebaseFunctions _functions;

  Future<void> saveDocumentAndUnlock({
    required String documentId,
    required String markdown,
    String? category,
    String? parentId,
  }) async {
    final callable = _functions.httpsCallable('saveDocument');
    final payload = <String, dynamic>{
      'documentId': documentId,
      'markdown': markdown,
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

  Future<void> saveDocument({
    required String documentId,
    required String markdown,
  }) async {
    final callable = _functions.httpsCallable('saveDocument');
    await callable.call({
      'documentId': documentId,
      'markdown': markdown,
      'releaseLock': false,
    });
  }

  Future<void> unlockDocument({required String documentId}) async {
    await _functions.httpsCallable('unlockDocument').call({
      'documentId': documentId,
    });
  }

  Future<void> lockDocument({required String documentId}) async {
    await _functions.httpsCallable('lockDocument').call({
      'documentId': documentId,
    });
  }

  Future<void> deleteDocument(String documentId) async {
    await _functions.httpsCallable('deleteDocument').call({
      'documentId': documentId,
    });
  }

  Future<void> restoreDocumentVersion({
    required String documentId,
    required String versionId,
  }) async {
    await _functions.httpsCallable('restoreDocumentVersion').call({
      'documentId': documentId,
      'versionId': versionId,
    });
  }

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

  Future<void> renameFolder({
    required String folderId,
    required String newName,
  }) async {
    await _firestore.collection('documents').doc(folderId).update({
      'title': newName,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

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

    final detail = DocumentDetail(
      id: docRef.id,
      title: name,
      category: category,
      parentId: parentId,
      markdownContent: '# $name\n\nEmpezá a escribir acá.',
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
      'markdownContent': detail.markdownContent,
      'author': ownerName,
      'authorUid': ownerId,
      'baseVersionId': null,
      'createdAt': now,
    });

    await batch.commit();
    return detail;
  }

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

    final detail = DocumentDetail(
      id: docRef.id,
      title: name,
      category: category,
      parentId: parentId,
      markdownContent: markdownContent,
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
      'markdownContent': markdownContent,
      'author': ownerName,
      'authorUid': ownerId,
      'baseVersionId': null,
      'createdAt': now,
    });

    await batch.commit();
    return detail;
  }
}

final documentsMutationServiceProvider = Provider<DocumentsMutationService>((ref) {
  return DocumentsMutationService(
    ref.read(firebaseFirestoreProvider),
    ref.read(firebaseFunctionsProvider),
  );
});
