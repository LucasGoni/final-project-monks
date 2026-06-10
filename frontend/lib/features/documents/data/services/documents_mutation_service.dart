import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monk_doc/shared/models/document_detail.dart';
import 'package:monk_doc/shared/providers/firebase_client_providers.dart';

class DocumentsMutationService {
  DocumentsMutationService(this._functions);
  // Para funcionar, esta clase necesita Firebase Fx (Cloud Fx)
  final FirebaseFunctions _functions;

  // Normalizacion de texto para evitar problemas de formato
  String _normalize(String text) {
    return text
        .trim()
        .replaceAll('\r\n', '\n')
        .replaceAll(RegExp(r'\n{3,}'), '\n\n');
  }

  // Convierte la respuesta de Firebase a un objeto DocumentDetail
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

  // Guarda y desbloquea el documento
  Future<void> saveDocumentAndUnlock({
    required String documentId,
    required String markdown,
    String? category,
    String? parentId,
  }) async {
    final callable = _functions.httpsCallable('saveDocument');

    final payload = <String, dynamic>{
      'documentId': documentId,
      'markdown': _normalize(markdown), 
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

  // Guarda el documento sin desbloquear (caso alternativo por ahora lo ideal es saveDocumentAndUnlock)
  Future<void> saveDocument({
    required String documentId,
    required String markdown,
    String? category,
    String? parentId,
  }) async {
    final callable = _functions.httpsCallable('saveDocument');

    final payload = <String, dynamic>{
      'documentId': documentId,
      'markdown': _normalize(markdown),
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

  // Desbloquea el documento manualmente
  Future<void> unlockDocument({required String documentId}) async {
    await _functions.httpsCallable('unlockDocument').call({
      'documentId': documentId,
    });
  }

  // Bloquea el documento 
  Future<void> lockDocument({required String documentId}) async {
    await _functions.httpsCallable('lockDocument').call({
      'documentId': documentId,
    });
  }

  // Elimina el documento
  Future<void> deleteDocument(String documentId) async {
    await _functions.httpsCallable('deleteDocument').call({
      'documentId': documentId,
    });
  }

  // Restaura una version del documento
  Future<void> restoreDocumentVersion({
    required String documentId,
    required String versionId,
  }) async {
    await _functions.httpsCallable('restoreDocumentVersion').call({
      'documentId': documentId,
      'versionId': versionId,
    });
  }

  // Mueve el documento a una carpeta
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

  // Crea una carpeta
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

  // Elimina una carpeta vacia (por ahora solo se puede eliminar una carpeta vacia)
  Future<void> deleteFolder({required String folderId}) async {
    await _functions.httpsCallable('deleteFolder').call({
      'folderId': folderId,
    });
  }

  // Renombra una carpeta
  Future<void> renameFolder({
    required String folderId,
    required String newName,
  }) async {
    await _functions.httpsCallable('renameFolder').call({
      'folderId': folderId,
      'newName': newName,
    });
  }

  // Crea un documento
  Future<DocumentDetail> createDocument({
    required String name,
    String parentId = '', //carpeta donde se va a crear
    String category = 'Documentación', // categoría por defecto
  }) async {
    final callable = _functions.httpsCallable('createDocument'); //llamamos a la Cloud Fx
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

  // Crea un documento desde un archivo markdown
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

// conecta el servicio con Riverpod que lo usa el provider para que cualquier pantalla pueda usar DocumentsMutationService
final documentsMutationServiceProvider =
    Provider<DocumentsMutationService>((ref) {
  return DocumentsMutationService(ref.read(firebaseFunctionsProvider));
});
