import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monk_doc/shared/enums/ui_state_variant.dart';
import 'package:monk_doc/shared/models/app_user.dart';
import 'package:monk_doc/shared/models/document_detail.dart';
import 'package:monk_doc/shared/models/document_node.dart';
import 'package:monk_doc/shared/models/document_version.dart';
import 'package:monk_doc/shared/models/review_request.dart';
import 'package:monk_doc/shared/models/search_result_item.dart';
import 'package:monk_doc/shared/models/user_role.dart';
import 'package:monk_doc/shared/providers/firebase_client_providers.dart';
import 'package:monk_doc/core/utils/date_utils.dart';

// proveedor de Firebase Auth State
final firebaseAuthStateProvider = StreamProvider<User?>((ref) {
  return ref.read(firebaseAuthProvider).authStateChanges();
});

// proveedor de Firebase Firestore Current User
final firestoreCurrentUserProvider = StreamProvider<AppUser?>((ref) {
  final firestore = ref.read(firebaseFirestoreProvider);
  final currentUid = ref.watch(firebaseAuthStateProvider).valueOrNull?.uid;

  if (currentUid == null) {
    return Stream<AppUser?>.value(null);
  }

  return firestore.collection('users').doc(currentUid).snapshots().map((doc) {
    if (!doc.exists) {
      return null;
    }

    final data = doc.data() ?? <String, dynamic>{};
    final fullName = (data['fullName'] ?? '').toString();


final createdAt = data['createdAt'];

return AppUser(
  id: doc.id,
  email: (data['email'] ?? '').toString(),
  fullName: fullName,
  initials: (data['initials'] ?? _buildInitials(fullName)).toString(),
  role: UserRole.normalizeStoredValue((data['role'] ?? '').toString()),
  memberSince: createdAt is Timestamp
      ? formatTimestamp(createdAt.toDate())
      : '',
);


  });
});

// construye las iniciales del nombre
String _buildInitials(String fullName) {
  final parts = fullName.trim().split(' ');
  if (parts.isEmpty || parts.first.isEmpty) return '';
  if (parts.length == 1) {
    return parts.first[0].toUpperCase();
  }
  return (parts[0][0] + parts[1][0]).toUpperCase();
}

// Lista todas las carpetas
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
            folderScope: data['folderScope'] as String?,
          );
        }).toList()
          ..sort((a, b) =>
              a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      });
});

// Lista documentos y carpetas según parentId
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
          final isFolder = data['isFolder'] == true;
          final folderScope = (data['folderScope'] ?? '').toString();

          if (isFolder && folderScope == 'shared') {
            return true;
          }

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

          
            ownerId: data['ownerId'] as String?,
            status: data['status'] as String?,
            folderScope: data['folderScope'] as String?,

          
            isLocked: data['isLocked'] == true,
            lockedByUserId: data['lockedByUserId'] as String?,
            lockedByFullName: data['lockedByFullName'] as String?,
            lockedAt: (data['lockedAt'] as Timestamp?)?.toDate(),
          );
        }).toList();
      });
});

// Lista de usuarios
final usersProvider = StreamProvider<List<AppUser>>((ref) {
  final firestore = ref.read(firebaseFirestoreProvider);

  return firestore.collection('users').snapshots().map((snapshot) {
    return snapshot.docs
        .map((doc) {
          final data = doc.data();
          final email = (data['email'] ?? '').toString().trim();
          final fullName = (data['fullName'] ?? '').toString().trim();
          final status = (data['status'] ?? '').toString().trim();

          if (status != 'active' || email.isEmpty || fullName.isEmpty) {
            return null;
          }
       
final createdAt = data['createdAt'];

return AppUser(
  id: doc.id,
  email: (data['email'] ?? '').toString(),
  fullName: fullName,
  initials: (data['initials'] ?? _buildInitials(fullName)).toString(),
  role: UserRole.normalizeStoredValue((data['role'] ?? '').toString()),
  memberSince: createdAt is Timestamp
      ? formatTimestamp(createdAt.toDate())
      : '',
);

        })
        .whereType<AppUser>()
        .toList()
      ..sort(
        (a, b) => a.fullName.toLowerCase().compareTo(b.fullName.toLowerCase()),
      );
  });
});

// Lista de documentos
final firestoreDocumentListingProvider = StreamProvider<List<DocumentNode>>((
  ref,
) {
  final firestore = ref.read(firebaseFirestoreProvider);
  final currentUid = ref.read(firebaseAuthProvider).currentUser?.uid;

  return firestore
      .collection('documents')
      .where('isDeleted', isEqualTo: false)
      .where('parentId', isEqualTo: '')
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
            name: data['title'] ?? 'Sin título',
            isFolder: false,
            parentId: data['parentId'],
            path: data['category'] ?? 'Documentación',
            updatedAt: formatTimestamp(data['updatedAt']),
            createdBy: data['createdBy'] as String?,
          );
        }).toList();
      });
});

// Lista de revisiones
final firestoreReviewsStreamProvider = StreamProvider<List<ReviewRequest>>((
  ref,
) {
  final firestore = ref.read(firebaseFirestoreProvider);
  return firestore
      .collection('reviews')
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((snap) => snap.docs.map(_reviewFromDoc).toList());
});

// Detalle de revisión
final reviewDetailProvider =
    Provider.family<
      AsyncValue<ReviewRequest>,
      ({String id, UiStateVariant variant})
    >((ref, args) {
      final currentUser = ref.watch(firestoreCurrentUserProvider).valueOrNull;
      final async = ref.watch(firestoreReviewsStreamProvider);
      return async.whenData((all) {
        return all.firstWhere(
          (r) => r.id == args.id && _isReviewVisibleToUser(r, currentUser),
          orElse: () => const ReviewRequest(
            id: 'empty',
            documentId: 'empty',
            documentName: 'Documento no disponible',
            requestedById: '',
            requestedBy: '-',
            timeLabel: '',
            status: '',
          ),
        );
      });
    });

// Lista de revisiones pendientes
final pendingReviewProvider =
    Provider.family<AsyncValue<List<ReviewRequest>>, UiStateVariant>((ref, _) {
      final currentUser = ref.watch(firestoreCurrentUserProvider).valueOrNull;
      return ref
          .watch(firestoreReviewsStreamProvider)
          .whenData(
            (all) => all
                .where((r) => r.status == 'Pendiente')
                .where((r) => _isReviewVisibleToUser(r, currentUser))
                .toList(),
          );
    });

// Lista de revisiones aprobadas
final approvedReviewProvider =
    Provider.family<AsyncValue<List<ReviewRequest>>, UiStateVariant>((ref, _) {
      final currentUser = ref.watch(firestoreCurrentUserProvider).valueOrNull;
      return ref
          .watch(firestoreReviewsStreamProvider)
          .whenData(
            (all) => all
                .where((r) => r.status == 'Aprobada')
                .where((r) => _isReviewVisibleToUser(r, currentUser))
                .toList(),
          );
    });

// Lista de revisiones rechazadas
final rejectedReviewProvider =
    Provider.family<AsyncValue<List<ReviewRequest>>, UiStateVariant>((ref, _) {
      final currentUser = ref.watch(firestoreCurrentUserProvider).valueOrNull;
      return ref
          .watch(firestoreReviewsStreamProvider)
          .whenData(
            (all) => all
                .where((r) => r.status == 'Rechazada')
                .where((r) => isActiveRejectedReview(r, all))
                .where((r) => _isReviewVisibleToUser(r, currentUser))
                .toList(),
          );
    });

// Lista de revisiones enviadas
final submittedReviewProvider =
    Provider.family<AsyncValue<List<ReviewRequest>>, UiStateVariant>((ref, _) {
      final currentUser = ref.watch(firestoreCurrentUserProvider).valueOrNull;
      return ref
          .watch(firestoreReviewsStreamProvider)
          .whenData(
            (all) => all
                .where((r) => r.status == 'Pendiente')
                .where((r) => _isReviewVisibleToUser(r, currentUser))
                .toList(),
          );
    });

// Lista de revisiones completadas
final completedReviewProvider =
    Provider.family<AsyncValue<List<ReviewRequest>>, UiStateVariant>((ref, _) {
      final currentUser = ref.watch(firestoreCurrentUserProvider).valueOrNull;
      return ref
          .watch(firestoreReviewsStreamProvider)
          .whenData(
            (all) => all
                .where((r) => r.status != 'Pendiente')
                .where((r) => _isReviewVisibleToUser(r, currentUser))
                .toList(),
          );
    });

ReviewRequest _reviewFromDoc(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
  final data = doc.data();
  return ReviewRequest(
    id: doc.id,
    documentId: (data['documentId'] as String?) ?? '',
    documentName: (data['documentName'] as String?) ?? '',
    requestedById: (data['requestedById'] as String?) ?? '',
    requestedBy: (data['requestedByFullName'] as String?) ?? '',
    timeLabel: formatTimestampWithTime(data['createdAt']),
    status: (data['status'] as String?) ?? '',
    reviewedVersionId: data['reviewedVersionId'] as String?,
    createdAt: data['createdAt'] as Timestamp?,
    decidedAt: data['decidedAt'] as Timestamp?,
  );
}

bool _isReviewVisibleToUser(ReviewRequest review, AppUser? currentUser) {
  if (currentUser == null) {
    return false;
  }

  return currentUser.role.isAdminRole || review.requestedById == currentUser.id;
}

// Lista de documentos recientes
final recentDocumentsFirestoreProvider = StreamProvider<List<DocumentNode>>((
  ref,
) {
  final firestore = ref.read(firebaseFirestoreProvider);
  final currentUid = ref.watch(firebaseAuthStateProvider).valueOrNull?.uid;

  if (currentUid == null) {
    return Stream<List<DocumentNode>>.value(const []);
  }

  return firestore
      .collection('documents')
      .where('isDeleted', isEqualTo: false)
      .snapshots()
      .asyncMap((snapshot) async {
        final List<DocumentNode> results = [];

        for (final doc in snapshot.docs) {
          final data = doc.data();
          final status = (data['status'] ?? '').toString();
          final ownerId = (data['ownerId'] ?? '').toString();
          if (status != 'Publicado' && ownerId != currentUid) {
            continue;
          }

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

          final formattedDate = formatTimestampWithTime(data['updatedAt']);

          final updatedLabel = updatedByName.isNotEmpty
              ? 'Actualizado el $formattedDate - por $updatedByName'
              : 'Actualizado el $formattedDate';

          results.add(
            DocumentNode(
              id: doc.id,
              name: data['title'] ?? 'Sin título',
              isFolder: false,
              parentId: data['parentId'],
              path: updatedByName.isNotEmpty
                  ? 'Actualizado por $updatedByName'
                  : 'Documento',
              updatedAt: updatedLabel,
              updatedAtRaw: data['updatedAt'],
              isLocked: data['isLocked'] ?? false,
              lockedAt: (data['lockedAt'] as Timestamp?)?.toDate(),
              lockedByUserId: data['lockedByUserId'],
              lockedByFullName: data['lockedByFullName'],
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

// Busca documentos
final firestoreSearchProvider =
    FutureProvider.family<List<SearchResultItem>, String>((ref, query) async {
      final functions = ref.read(firebaseFunctionsProvider);
      final normalizedQuery = query.trim().toLowerCase();

      if (normalizedQuery.isEmpty) {
        return [];
      }

      final callable = functions.httpsCallable('searchDocuments');
      final result = await callable.call(<String, dynamic>{
        'query': normalizedQuery,
      });

      final rawItems = (result.data as Map<String, dynamic>)['items'] as List<dynamic>?;
      if (rawItems == null) {
        return [];
      }

      return rawItems.map((item) {
        final data = Map<String, dynamic>.from(item as Map<dynamic, dynamic>);

        return SearchResultItem(
          doc: DocumentNode(
            id: data['id'] as String? ?? '',
            name: data['title'] as String? ?? 'Sin título',
            path: data['category'] != null && (data['category'] as String).isNotEmpty
                ? 'En ${data['category'] as String}'
                : 'Documentación',
            isFolder: false,
            parentId: data['parentId'] as String?,
            updatedAt: data['updatedAt'] as String? ?? '',
            createdBy: data['updatedBy'] as String? ?? '',
            isLocked: data['isLocked'] as bool? ?? false,
            lockedByUserId: data['lockedByUserId'] as String?,
            lockedByFullName: data['lockedByFullName'] as String?,
          ),
        );
      }).toList();
    });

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

// Detalle de documento
final firestoreDocumentDetailStreamProvider =
    StreamProvider.family<DocumentDetail, String>((ref, documentId) {
      final firestore = ref.read(firebaseFirestoreProvider);

      return firestore.collection('documents').doc(documentId).snapshots().map((
        docSnap,
      ) {
        if (!docSnap.exists) {
          throw Exception('Documento no encontrado');
        }
        return DocumentDetail.fromFirestore(docSnap);
      });
    });

// Lista de versiones de documento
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

            final currentVersionId =
                documentSnap.data()?['currentVersionId'] as String?;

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

// Detalle de versión de documento
final firestoreDocumentVersionProvider =
    Provider.family<
      AsyncValue<DocumentVersion>,
      ({String documentId, String versionId})
    >((ref, args) {
      final versionsAsync = ref.watch(
        firestoreDocumentVersionsProvider(args.documentId),
      );

      return versionsAsync.whenData((versions) {
        final matches = versions
            .where((version) => version.id == args.versionId)
            .toList();

        if (matches.isEmpty) {
          throw Exception('Versión no encontrada');
        }

        return matches.first;
      });
    });

// Servicio de lock
final lockServiceProvider = Provider<LockService>((ref) {
  final firestore = ref.read(firebaseFirestoreProvider);
  return LockService(firestore);
});

class LockService {
  LockService(this.firestore);
  final FirebaseFirestore firestore;

  Future<void> releaseLockIfExpired(dynamic doc) async {
    final bool isExpired = doc.isLockExpired;
    if (!isExpired) return;
    await firestore.collection('documents').doc(doc.id).update({
      'isLocked': false,
      'lockedByUserId': null,
      'lockedByFullName': null,
      'lockedAt': null,
    });
  }
}
