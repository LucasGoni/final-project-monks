import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monk_doc/shared/models/document_node.dart';
import 'package:monk_doc/shared/providers/app_providers.dart';
import 'package:monk_doc/shared/utils/timestamp_utils.dart';
import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;

/// 📁 Lista todas las carpetas (isFolder == true, no eliminadas)
final firestoreFoldersProvider =
    StreamProvider<List<DocumentNode>>((ref) {
  final firestore = ref.read(firebaseFirestoreProvider);

  return firestore
      .collection('documents')
      .where('isDeleted', isEqualTo: false)
      .where('isFolder', isEqualTo: true)
      .snapshots()
      .map((snapshot) {
        return snapshot.docs.map((doc) {
          final data = doc.data();
          final title = (data['title'] ?? 'Sin título') as String;

          return DocumentNode(
            id: doc.id,
            name: title,
            isFolder: true,
            parentId: data['parentId'] as String?,
            path: title,

            updatedAt: formatTimestamp(data['updatedAt']),
            createdBy: data['createdBy'] as String?,

            // ✅ AGREGADO (aunque no se usa en carpetas, no rompe nada)
            ownerId: data['ownerId'] as String?,
            status: data['status'] as String?,
          );
        }).toList()
          ..sort((a, b) =>
              a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      });
});

/// 📁 Lista documentos y carpetas según parentId
final firestoreDocumentsByParentProvider =
    StreamProvider.family<List<DocumentNode>, String>((ref, parentId) {
  final firestore = ref.read(firebaseFirestoreProvider);
  final currentUid = ref.read(firebaseAuthProvider).currentUser?.uid;

  return firestore
      .collection('documents')
      .where('isDeleted', isEqualTo: false)
      .where('parentId', isEqualTo: parentId)
      .snapshots()
      .map((snapshot) {
        return snapshot.docs.where((doc) {
          final data = doc.data();
          final status = (data['status'] ?? '').toString();
          final ownerId = (data['ownerId'] ?? '').toString();

          return status == 'Publicado' || ownerId == currentUid;
        }).map((doc) {
          final data = doc.data();

          return DocumentNode(
            id: doc.id,
            name: (data['title'] ?? 'Sin título') as String,
            isFolder: (data['isFolder'] ?? false) as bool,
            parentId: data['parentId'] as String?,
            path: (data['category'] ?? '') as String,

            updatedAt: formatTimestamp(data['updatedAt']),
            createdBy: data['createdBy'] as String?,

            // ✅ ✅ CLAVE (ESTO SOLUCIONA TODO)
            ownerId: data['ownerId'] as String?,
            status: data['status'] as String?,

            // 🔒 lock
            isLocked: data['isLocked'] == true,
            lockedByUserId: data['lockedByUserId'] as String?,
            lockedByFullName: data['lockedByFullName'] as String?,
            lockedAt: (data['lockedAt'] as Timestamp?)?.toDate(),
          );
        }).toList();
      });
});
