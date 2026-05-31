import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monk_doc/shared/models/document_detail.dart';
import 'package:monk_doc/shared/providers/firebase_providers.dart';

class DocumentService {
  final FirebaseFunctions functions;
  final FirebaseFirestore firestore;

  /// Constructor: inyecta Firebase Functions y Firestore
  DocumentService(this.functions, this.firestore);

  // 🗑️ Eliminar documento
  Future<void> deleteDocument(String documentId) async {
    final callable = functions.httpsCallable('deleteDocument');

    await callable.call({
      'documentId': documentId,
    });
  }

  // 🔒 Bloquear documento (lock)
  Future<void> lockDocument(String documentId) async {
    final callable = functions.httpsCallable('lockDocument');

    await callable.call({
      'documentId': documentId,
    });
  }

  // 🔓 Desbloquear documento (unlock)
  Future<void> unlockDocument(String documentId) async {
    final callable = functions.httpsCallable('unlockDocument');

    await callable.call({
      'documentId': documentId,
    });
  }

// 💾 Guardar documento (sin liberar lock)
Future<void> saveDocument({
  required String documentId,
  required String markdown,
}) async {
  final callable = functions.httpsCallable('saveDocument');

  await callable.call({
    'documentId': documentId,
    'markdown': markdown,
    'releaseLock': false,
  });
}

// 💾 Guardar documento y liberar lock
Future<void> saveDocumentAndUnlock({
  required String documentId,
  required String markdown,
}) async {
  final callable = functions.httpsCallable('saveDocument');

  await callable.call({
    'documentId': documentId,
    'markdown': markdown,
    'releaseLock': true,
  });
}



// 🔄 Restaurar versión del documento
Future<void> restoreDocumentVersion({
  required String documentId,
  required String versionId,
}) async {
  final callable = functions.httpsCallable('restoreDocumentVersion');

  await callable.call({
    'documentId': documentId,
    'versionId': versionId,
  });
}

// 📂 Mover documento a carpeta
Future<void> moveDocumentToFolder({
  required String documentId,
  required String folderId,
}) async {
  await firestore.collection('documents').doc(documentId).update({
    'parentId': folderId,
  });
}

// 📁 Crear carpeta
Future<void> createFolder({
  required String name,
  required String parentId,
  required String createdByUid,
}) async {
  await firestore.collection('documents').add({
    'title': name,
    'isFolder': true,
    'parentId': parentId,
    'isDeleted': false,
    'createdBy': createdByUid,
    'createdAt': FieldValue.serverTimestamp(),
    'updatedAt': FieldValue.serverTimestamp(),
  });
}

// ✏️ Renombrar carpeta
Future<void> renameFolder({
  required String folderId,
  required String newName,
}) async {
  await firestore.collection('documents').doc(folderId).update({
    'title': newName,
    'updatedAt': FieldValue.serverTimestamp(),
  });
}
///Crear documento.
Future<DocumentDetail> createDocument({
  required String name,
  required String userId,
  required String userFullName,
  String parentId = '',
}) async {
  final now = Timestamp.now();
  final docRef = firestore.collection('documents').doc();
  const initialVersionLabel = 'v1.0';

  final detail = DocumentDetail(
    id: docRef.id,
    title: name,
    category: 'Guías',
    parentId: parentId,
    markdownContent: '# $name\n\nEmpezá a escribir acá.',
    versionLabel: initialVersionLabel,
    createdAt: now,
    createdBy: userFullName,
    updatedAt: now,
    updatedBy: userFullName,
    status: 'Borrador',
    ownerId: userId,
    ownerName: userFullName,
  );

  final initialVersionRef = docRef.collection('versions').doc();
  final batch = firestore.batch();

  batch.set(docRef, {
    ...detail.toFirestore(),
    'versionNumber': 1,
    'versionLabel': initialVersionLabel,
    'currentVersionId': initialVersionRef.id,
    'isLocked': false,
    'lockedByUserId': null,
    'lockedByFullName': null,
    'lockedAt': null,
    'createdByUid': userId,
    'updatedByUid': userId,
    'isDeleted': false,
  });

  batch.set(initialVersionRef, {
    'id': initialVersionRef.id,
    'versionNumber': 1,
    'versionLabel': initialVersionLabel,
    'markdownContent': detail.markdownContent,
    'author': userFullName,
    'authorUid': userId,
    'createdAt': now,
  });

  await batch.commit();

  return detail;
}

////Crear documento a partir de archivo markdown
Future<DocumentDetail> createDocumentFromMarkdownFile({
  required String name,
  required String markdownContent,
  required String userId,
  required String userFullName,
  String parentId = '',
}) async {
  final now = Timestamp.now();
  final docRef = firestore.collection('documents').doc();
  const initialVersionLabel = 'v1.0';

  final detail = DocumentDetail(
    id: docRef.id,
    title: name,
    category: 'Guías',
    parentId: parentId,
    markdownContent: markdownContent,
    versionLabel: initialVersionLabel,
    createdAt: now,
    createdBy: userFullName,
    updatedAt: now,
    updatedBy: userFullName,
    status: 'Borrador',
    ownerId: userId,
    ownerName: userFullName,
  );

  final initialVersionRef = docRef.collection('versions').doc();
  final batch = firestore.batch();

  batch.set(docRef, {
    ...detail.toFirestore(),
    'versionNumber': 1,
    'versionLabel': initialVersionLabel,
    'currentVersionId': initialVersionRef.id,
    'isLocked': false,
    'lockedByUserId': null,
    'lockedByFullName': null,
    'lockedAt': null,
    'createdByUid': userId,
    'updatedByUid': userId,
    'isDeleted': false,
  });

  batch.set(initialVersionRef, {
    'id': initialVersionRef.id,
    'versionNumber': 1,
    'versionLabel': initialVersionLabel,
    'markdownContent': markdownContent,
    'author': userFullName,
    'authorUid': userId,
    'createdAt': now,
  });

  await batch.commit();

  return detail;
}

}

/// ✅ Provider del servicio (fuera de la clase)
/// Permite acceder al DocumentService desde cualquier parte usando ref.read(...)
final documentServiceProvider = Provider<DocumentService>((ref) {
  return DocumentService(
    ref.read(firebaseFunctionsProvider),
    ref.read(firebaseFirestoreProvider),
  );
});


