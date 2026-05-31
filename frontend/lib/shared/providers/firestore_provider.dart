import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monk_doc/shared/enums/ui_state_variant.dart';
import 'package:monk_doc/shared/models/document_detail.dart';
import 'package:monk_doc/shared/models/document_node.dart';
import 'package:monk_doc/shared/models/document_version.dart';
import 'package:monk_doc/shared/models/review_request.dart';
import 'package:monk_doc/shared/providers/firebase_providers.dart';
import 'package:monk_doc/shared/utils/timestamp_utils.dart';

/// =====================================================
/// Firestore providers: documentos y carpetas
/// =====================================================
/// Proveedores que listan documentos/carpetas y cargan datos básicos
final firestoreDocumentsByParentProvider =
    StreamProvider.family<List<DocumentNode>, String>((ref, parentId) {
  final firestore = ref.read(firebaseFirestoreProvider);

  return firestore
      .collection('documents')
      .where('isDeleted', isEqualTo: false)
      .where('parentId', isEqualTo: parentId)
      .snapshots()
      .map((snapshot) {
        return snapshot.docs.map((doc) {
          final data = doc.data();

          return DocumentNode(
            id: doc.id,
            name: (data['title'] ?? 'Sin título') as String,
            isFolder: (data['isFolder'] ?? false) as bool,
            parentId: data['parentId'] as String?,
            path: (data['category'] ?? '') as String,
            updatedAt: formatTimestamp(data['updatedAt']),
            createdBy: data['createdBy'] as String?,
            isLocked: data['isLocked'] == true,
            lockedByUserId: data['lockedByUserId'] as String?,
            lockedByFullName: data['lockedByFullName'] as String?,
            lockedAt: (data['lockedAt'] as Timestamp?)?.toDate(),
          );
        }).toList();
      });
});

/// Documentos de primer nivel para el explorador raíz
final firestoreDocumentListingProvider = StreamProvider<List<DocumentNode>>(
  (ref) {
    final firestore = ref.read(firebaseFirestoreProvider);

    return firestore
        .collection('documents')
        .where('isDeleted', isEqualTo: false)
        .where('parentId', isEqualTo: '')
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((doc) {
            final data = doc.data();

            return DocumentNode(
              id: doc.id,
              name: data['title'] ?? 'Sin título',
              isFolder: false,
              parentId: data['parentId'] as String?,
              path: data['category'] ?? 'Documentación',
              updatedAt: formatTimestamp(data['updatedAt']),
              createdBy: data['createdBy'] as String?,
            );
          }).toList();
        });
  },
);

/// Document detail fetch a demanda (single shot)
final firestoreDocumentDetailProvider =
    FutureProvider.family<DocumentDetail, String>((ref, documentId) async {
  final firestore = ref.read(firebaseFirestoreProvider);

  final docSnap = await firestore
      .collection('documents')
      .doc(documentId)
      .get();

  if (!docSnap.exists) {
    throw Exception('Documento no encontrado');
  }

  return DocumentDetail.fromFirestore(docSnap);
});

/// Document detail stream para UI reactiva de edición
final firestoreDocumentDetailStreamProvider =
    StreamProvider.family<DocumentDetail, String>((ref, documentId) {
  final firestore = ref.read(firebaseFirestoreProvider);

  return firestore
      .collection('documents')
      .doc(documentId)
      .snapshots()
      .map((docSnap) {
    if (!docSnap.exists) {
      throw Exception('Documento no encontrado');
    }
    return DocumentDetail.fromFirestore(docSnap);
  });
});

/// Documentos recientes con etiqueta de usuario que actualizó
final recentDocumentsFirestoreProvider =
    StreamProvider<List<DocumentNode>>((ref) {
  final firestore = ref.read(firebaseFirestoreProvider);

  return firestore
      .collection('documents')
      .where('isDeleted', isEqualTo: false)
      .snapshots()
      .asyncMap((snapshot) async {
        final List<DocumentNode> results = [];

        for (final doc in snapshot.docs) {
          final data = doc.data();
          final String? updatedByUid = data['updatedByUid'];
          String updatedByName = '';

          if (updatedByUid != null && updatedByUid.isNotEmpty) {
            final userSnap = await firestore
                .collection('users')
                .doc(updatedByUid)
                .get();

            if (userSnap.exists) {
              updatedByName = userSnap.data()?['fullName'] as String? ?? '';
            }
          }

          final formattedDate = formatTimestamp(data['updatedAt']);
          final updatedLabel = updatedByName.isNotEmpty
              ? 'Actualizado el $formattedDate - por $updatedByName'
              : 'Actualizado el $formattedDate';

          results.add(
            DocumentNode(
              id: doc.id,
              name: data['title'] ?? 'Sin título',
              isFolder: false,
              parentId: data['parentId'] as String?,
              path: updatedByName.isNotEmpty
                  ? 'Actualizado por $updatedByName'
                  : 'Documento',
              updatedAt: updatedLabel,
              updatedAtRaw: data['updatedAt'] as Timestamp?,
              isLocked: data['isLocked'] ?? false,
              lockedAt: (data['lockedAt'] as Timestamp?)?.toDate(),
              lockedByUserId: data['lockedByUserId'] as String?,
              lockedByFullName: data['lockedByFullName'] as String?,
            ),
          );
        }

        results.sort((a, b) {
          final aTime = a.updatedAtRaw ?? Timestamp(0, 0);
          final bTime = b.updatedAtRaw ?? Timestamp(0, 0);
          return bTime.compareTo(aTime);
        });

        return results.take(5).toList();
      });
});

/// =====================================================
/// Firestore providers: versiones de documentos
/// =====================================================
/// Stream de versiones disponibles para un documento
final firestoreDocumentVersionsProvider =
    StreamProvider.family<List<DocumentVersion>, String>((ref, documentId) {
  final firestore = ref.read(firebaseFirestoreProvider);

  return firestore
      .collection('documents')
      .doc(documentId)
      .snapshots()
      .asyncMap((documentSnap) async {
        if (!documentSnap.exists) {
          throw Exception('Documento no encontrado');
        }

        final currentVersionId = documentSnap.data()?['currentVersionId'] as String?;

        final versionsSnapshot = await firestore
            .collection('documents')
            .doc(documentId)
            .collection('versions')
            .orderBy('versionNumber', descending: true)
            .get();

        return versionsSnapshot.docs
            .map(
              (versionSnap) => DocumentVersion.fromFirestore(
                versionSnap,
                isCurrent: versionSnap.id == currentVersionId,
              ),
            )
            .toList();
      });
});

/// Detalle de una versión específica
final firestoreDocumentVersionProvider =
    FutureProvider.family<
      DocumentVersion,
      ({String documentId, String versionId})
    >((ref, args) async {
  final firestore = ref.read(firebaseFirestoreProvider);

  final documentSnap = await firestore
      .collection('documents')
      .doc(args.documentId)
      .get();

  if (!documentSnap.exists) {
    throw Exception('Documento no encontrado');
  }

  final currentVersionId =
      documentSnap.data()?['currentVersionId'] as String?;

  final versionSnap = await firestore
      .collection('documents')
      .doc(args.documentId)
      .collection('versions')
      .doc(args.versionId)
      .get();

  if (!versionSnap.exists) {
    throw Exception('Versión no encontrada');
  }

  return DocumentVersion.fromFirestore(
    versionSnap,
    isCurrent: versionSnap.id == currentVersionId,
  );
});

/// =====================================================
/// Firestore providers: revisiones
/// =====================================================
/// Flujo principal de revisiones y filtros por estado
final firestoreReviewsStreamProvider = StreamProvider<List<ReviewRequest>>(
  (ref) {
    final firestore = ref.read(firebaseFirestoreProvider);
    return firestore
        .collection('reviews')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(_reviewFromDoc).toList());
  },
);

/// Detalle de revisión a partir del stream de revisiones
final reviewDetailProvider =
    Provider.family<AsyncValue<ReviewRequest>, ({String id, UiStateVariant variant})>(
  (ref, args) {
    final async = ref.watch(firestoreReviewsStreamProvider);
    return async.whenData((all) {
      return all.firstWhere(
        (r) => r.id == args.id,
        orElse: () => const ReviewRequest(
          id: 'empty',
          documentId: 'empty',
          documentName: 'Documento no disponible',
          requestedBy: '-',
          timeLabel: '',
          status: '',
        ),
      );
    });
  },
);

/// Listado de revisiones pendientes
final pendingReviewProvider =
    Provider.family<AsyncValue<List<ReviewRequest>>, UiStateVariant>((ref, _) {
  return ref.watch(firestoreReviewsStreamProvider).whenData(
        (all) => all.where((r) => r.status == 'Pendiente').toList(),
      );
});

/// Listado de revisiones aprobadas
final approvedReviewProvider =
    Provider.family<AsyncValue<List<ReviewRequest>>, UiStateVariant>((ref, _) {
  return ref.watch(firestoreReviewsStreamProvider).whenData(
        (all) => all.where((r) => r.status == 'Aprobada').toList(),
      );
});

/// Listado de revisiones rechazadas
final rejectedReviewProvider =
    Provider.family<AsyncValue<List<ReviewRequest>>, UiStateVariant>((ref, _) {
  return ref.watch(firestoreReviewsStreamProvider).whenData(
        (all) => all.where((r) => r.status == 'Rechazada').toList(),
      );
});

/// Listado de revisiones enviadas (pendientes)
final submittedReviewProvider =
    Provider.family<AsyncValue<List<ReviewRequest>>, UiStateVariant>((ref, _) {
  return ref.watch(firestoreReviewsStreamProvider).whenData(
        (all) => all.where((r) => r.status == 'Pendiente').toList(),
      );
});

/// Listado de revisiones completadas o no pendientes
final completedReviewProvider =
    Provider.family<AsyncValue<List<ReviewRequest>>, UiStateVariant>((ref, _) {
  return ref.watch(firestoreReviewsStreamProvider).whenData(
        (all) => all.where((r) => r.status != 'Pendiente').toList(),
      );
});



/// =====================================================
/// Helpers internos
/// =====================================================
ReviewRequest _reviewFromDoc(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
  final data = doc.data();
  return ReviewRequest(
    id: doc.id,
    documentId: (data['documentId'] as String?) ?? '',
    documentName: (data['documentName'] as String?) ?? '',
    requestedBy: (data['requestedByFullName'] as String?) ?? '',
    timeLabel: formatTimestamp(data['createdAt'] as Timestamp?),
    status: (data['status'] as String?) ?? '',
  );
}
