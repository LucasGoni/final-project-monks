import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monk_doc/shared/models/document_detail.dart';
import 'package:monk_doc/shared/providers/firebase_client_providers.dart';

class DocumentsMutationService {
  DocumentsMutationService(this._functions, this._firestore, this._auth);

  final FirebaseFunctions _functions;
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  /// ✅ NORMALIZACIÓN (🔥 CLAVE)
  String _normalize(String text) {
    return text
        .trim()
        .replaceAll('\r\n', '\n')
        .replaceAll(RegExp(r'\n{3,}'), '\n\n');
  }

  DocumentDetail _documentFromResponse(Map<dynamic, dynamic> raw) {
    final createdAtMillis = (raw['createdAtMillis'] as num?)?.toInt() ?? 0;
    final updatedAtMillis = (raw['updatedAtMillis'] as num?)?.toInt() ?? 0;

    return DocumentDetail(
      id: (raw['id'] ?? '').toString(),
      title: (raw['title'] ?? '').toString(),
      category: (raw['category'] ?? '').toString(),
      parentId: (raw['parentId'] ?? '').toString(),
      markdownContent: (raw['markdownContent'] ?? '').toString(),
      versionLabel: (raw['versionLabel'] ?? 'v0.0').toString(),
      createdAt: Timestamp.fromMillisecondsSinceEpoch(createdAtMillis),
      createdBy: (raw['createdBy'] ?? '').toString(),
      updatedAt: Timestamp.fromMillisecondsSinceEpoch(updatedAtMillis),
      updatedBy: (raw['updatedBy'] ?? '').toString(),
      status: (raw['status'] ?? 'Borrador').toString(),
      ownerId: (raw['ownerId'] ?? '').toString(),
      ownerName: (raw['ownerName'] ?? '').toString(),
      publishedMarkdownContent:
          (raw['publishedMarkdownContent'] ?? '').toString(),
      publishedVersionId: raw['publishedVersionId']?.toString(),
      isLocked: raw['isLocked'] as bool? ?? false,
      lockedByUserId: raw['lockedByUserId']?.toString(),
      lockedByFullName: raw['lockedByFullName']?.toString(),
      lockedAt: null,
    );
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

  /// 🔓 unlock manual (directo a Firestore, sin Cloud Function)
  Future<void> unlockDocument({required String documentId}) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw Exception('No autenticado');

    final docRef = _firestore.collection('documents').doc(documentId);

    await _firestore.runTransaction((tx) async {
      final snap = await tx.get(docRef);
      if (!snap.exists) {
        throw Exception('Documento no encontrado');
      }

      final data = snap.data()!;
      final lockedAt = data['lockedAt'] as Timestamp?;
      final isExpired = lockedAt != null &&
          DateTime.now().difference(lockedAt.toDate()).inMilliseconds > 3600000;
      final isOwner = data['lockedByUserId'] == uid;
      final isLocked = data['isLocked'] as bool? ?? false;

      if (isLocked && !isExpired && !isOwner) {
        throw Exception('No podés desbloquear este documento');
      }

      if (!isLocked) return;

      tx.update(docRef, {
        'isLocked': false,
        'lockedByUserId': null,
        'lockedByFullName': null,
        'lockedAt': null,
        'updatedAt': FieldValue.serverTimestamp(),
      });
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
    await _functions.httpsCallable('moveDocumentToFolder').call({
      'documentId': documentId,
      'folderId': folderId,
      'category': category,
    });
  }

  /// 📁 create folder
  Future<void> createFolder({
    required String name,
    required String parentId,
    String folderScope = 'personal',
  }) async {
    await _functions.httpsCallable('createFolder').call({
      'name': name,
      'parentId': parentId,
      'folderScope': folderScope,
    });
  }

  /// 🗑️ delete empty folder
  Future<void> deleteFolder({required String folderId}) async {
    await _functions.httpsCallable('deleteFolder').call({
      'folderId': folderId,
    });
  }

  /// ✏️ rename folder
  Future<void> renameFolder({
    required String folderId,
    required String newName,
  }) async {
    await _functions.httpsCallable('renameFolder').call({
      'folderId': folderId,
      'newName': newName,
    });
  }

  /// 📄 create document
  Future<DocumentDetail> createDocument({
    required String name,
    String parentId = '',
    String category = 'Documentación',
  }) async {
    final callable = _functions.httpsCallable('createDocument');
    final response = await callable.call(<String, dynamic>{
      'name': name,
      'parentId': parentId,
      'category': category,
    });
    final data = Map<dynamic, dynamic>.from(
      response.data as Map<dynamic, dynamic>,
    );
    return _documentFromResponse(
      Map<dynamic, dynamic>.from(data['document'] as Map<dynamic, dynamic>),
    );
  }

  /// 📄 create desde markdown file
  Future<DocumentDetail> createDocumentFromMarkdownFile({
    required String name,
    required String markdownContent,
    String parentId = '',
    String category = 'Guías',
  }) async {
    final callable = _functions.httpsCallable('createDocumentFromMarkdownFile');
    final response = await callable.call(<String, dynamic>{
      'name': name,
      'markdownContent': _normalize(markdownContent),
      'parentId': parentId,
      'category': category,
    });
    final data = Map<dynamic, dynamic>.from(
      response.data as Map<dynamic, dynamic>,
    );
    return _documentFromResponse(
      Map<dynamic, dynamic>.from(data['document'] as Map<dynamic, dynamic>),
    );
  }
}

final documentsMutationServiceProvider =
    Provider<DocumentsMutationService>((ref) {
  return DocumentsMutationService(
    ref.read(firebaseFunctionsProvider),
    ref.read(firebaseFirestoreProvider),
    ref.read(firebaseAuthProvider),
  );
});
