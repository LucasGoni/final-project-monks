import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monk_doc/core/utils/mock_async.dart';
import 'package:monk_doc/shared/enums/ui_state_variant.dart';
import 'package:monk_doc/shared/mocks/mock_data.dart';
import 'package:monk_doc/shared/models/app_user.dart';
import 'package:monk_doc/shared/models/dashboard_item.dart';
import 'package:monk_doc/shared/models/document_detail.dart';
import 'package:monk_doc/shared/models/document_node.dart';
import 'package:monk_doc/shared/models/document_version.dart';
import 'package:monk_doc/shared/models/review_request.dart';
import 'package:monk_doc/shared/models/role_permission.dart';
import 'package:monk_doc/shared/models/search_result_item.dart';
import 'package:monk_doc/shared/models/settings_item.dart';
import 'package:monk_doc/shared/models/user_role.dart';

final firebaseAuthProvider = Provider<FirebaseAuth>((ref) {
  return FirebaseAuth.instance;
});

final firebaseFirestoreProvider = Provider<FirebaseFirestore>((ref) {
  return FirebaseFirestore.instance;
});

final firebaseFunctionsProvider = Provider<FirebaseFunctions>((ref) {
  return FirebaseFunctions.instanceFor(region: 'us-central1');
});

String _normalizeStoredRole(dynamic value) {
  return UserRole.normalizeStoredValue((value ?? '').toString());
}

String _buildInitials(String fullName) {
  final parts = fullName.trim().split(' ');
  if (parts.isEmpty || parts.first.isEmpty) return '';
  if (parts.length == 1) {
    return parts.first[0].toUpperCase();
  }
  return (parts[0][0] + parts[1][0]).toUpperCase();
}

class ReviewAlreadyPendingException implements Exception {
  const ReviewAlreadyPendingException();
}

class AppSessionState {
  const AppSessionState({
    required this.isAuthenticated,
    required this.currentUser,
    required this.dashboardActions,
    required this.documentTree,
    required this.documentListing,
    required this.recentDocuments,
    required this.documents,
    required this.documentVersions,
    required this.pendingReviews,
    required this.submittedReviews,
    required this.completedReviews,
    required this.roles,
    required this.settings,
  });

  final bool isAuthenticated;
  final AppUser currentUser;
  final List<DashboardItem> dashboardActions;
  final List<DocumentNode> documentTree;
  final List<DocumentNode> documentListing;
  final List<DocumentNode> recentDocuments;
  final Map<String, DocumentDetail> documents;
  final Map<String, List<DocumentVersion>> documentVersions;
  final List<ReviewRequest> pendingReviews;
  final List<ReviewRequest> submittedReviews;
  final List<ReviewRequest> completedReviews;
  final List<RolePermission> roles;
  final List<SettingsItem> settings;

  factory AppSessionState.initial({bool isAuthenticated = false}) {
    return AppSessionState(
      isAuthenticated: isAuthenticated,
      currentUser: MockData.currentUser,
      dashboardActions: MockData.dashboardActions,
      documentTree: MockData.documentTree,
      documentListing: MockData.documentListing,
      recentDocuments: MockData.recentDocuments,
      documents: {MockData.documentDetail.id: MockData.documentDetail},
      documentVersions: {MockData.documentDetail.id: MockData.versions},
      pendingReviews: MockData.pendingReviewRequests,
      submittedReviews: MockData.submittedReviewRequests,
      completedReviews: MockData.completedReviewRequests,
      roles: MockData.roles,
      settings: MockData.settings,
    );
  }

  AppSessionState copyWith({
    bool? isAuthenticated,
    AppUser? currentUser,
    List<DashboardItem>? dashboardActions,
    List<DocumentNode>? documentTree,
    List<DocumentNode>? documentListing,
    List<DocumentNode>? recentDocuments,
    Map<String, DocumentDetail>? documents,
    Map<String, List<DocumentVersion>>? documentVersions,
    List<ReviewRequest>? pendingReviews,
    List<ReviewRequest>? submittedReviews,
    List<ReviewRequest>? completedReviews,
    List<RolePermission>? roles,
    List<SettingsItem>? settings,
  }) {
    return AppSessionState(
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      currentUser: currentUser ?? this.currentUser,
      dashboardActions: dashboardActions ?? this.dashboardActions,
      documentTree: documentTree ?? this.documentTree,
      documentListing: documentListing ?? this.documentListing,
      recentDocuments: recentDocuments ?? this.recentDocuments,
      documents: documents ?? this.documents,
      documentVersions: documentVersions ?? this.documentVersions,
      pendingReviews: pendingReviews ?? this.pendingReviews,
      submittedReviews: submittedReviews ?? this.submittedReviews,
      completedReviews: completedReviews ?? this.completedReviews,
      roles: roles ?? this.roles,
      settings: settings ?? this.settings,
    );
  }
}

class AppSessionController extends Notifier<AppSessionState> {
  FirebaseAuth get _auth => ref.read(firebaseAuthProvider);
  FirebaseFunctions get _functions => ref.read(firebaseFunctionsProvider);

  StreamSubscription<User?>? _authSub;

  @override
  AppSessionState build() {
    _authSub = _auth.authStateChanges().listen(_onAuthChanged);

    ref.onDispose(() {
      _authSub?.cancel();
    });

    return AppSessionState.initial(isAuthenticated: false);
  }

  bool canEditNow(DocumentDetail doc) {
    final user = state.currentUser;

    final canEdit = user.role.canEditDocuments || user.id == doc.ownerId;

    final notLocked = !doc.isLockedValid || doc.lockedByUserId == user.id;

    return canEdit && notLocked;
  }

  /////////////////////////////////////////////////////////////////////////////////
  bool canUnlockDocument(DocumentDetail doc) {
    final user = state.currentUser;

    final isOwner = doc.lockedByUserId == user.id;
    final isAdmin = user.role.isAdminRole;

    return doc.isLockedValid && (isOwner || isAdmin);
  }

  /////////////////////////////////////////////////////////////////////////////////
  bool canSubmitReview(DocumentDetail doc) {
    final user = state.currentUser;

    return user.role.canEditDocuments || user.id == doc.ownerId;
  }

  /////////////////////////////////////////////////////////////
  bool isLockedByOther(DocumentDetail doc) {
    final user = state.currentUser;

    return doc.isLockedValid && doc.lockedByUserId != user.id;
  }

  Future<void> tryEditDocument({required DocumentDetail document}) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Usuario no autenticado');
    }

    await lockDocument(documentId: document.id);
  }

  Future<void> tryUnlockDocument(DocumentDetail document) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Usuario no autenticado');
    }

    if (!canUnlockDocument(document)) {
      throw Exception('No tenés permisos para desbloquear.');
    }

    await unlockDocument(documentId: document.id);
  }

  Future<void> tryDeleteDocument(String documentId) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Usuario no autenticado');
    }

    await deleteDocument(documentId);
  }

  Future<void> trySendDocumentToReview(DocumentDetail document) async {
    try {
      await sendDocumentToReview(document.id);
    } catch (e) {
      if (e is FirebaseFunctionsException) {
        if (e.code == 'already-exists') {
          throw Exception('El documento ya tiene una revisión pendiente.');
        }
        throw Exception(e.message ?? 'Error del servidor');
      }
      throw Exception('No pudimos enviar el documento a revisión.');
    }
  }

  // Save document with all validations
  ////////////////////////////////////////////////////////////////////////////////////////////////

  void _onAuthChanged(User? user) {
    if (user == null) {
      state = AppSessionState.initial(isAuthenticated: false);
      return;
    }

    state = state.copyWith(
      isAuthenticated: true,
      currentUser: AppUser(
        id: user.uid,
        email: user.email ?? '',
        fullName: user.displayName ?? '',
        initials: _buildInitials(user.displayName ?? ''),
        role: '',
        memberSince: '',
      ),
    );

    _loadUserFromFirestoreByUid(user.uid);
  }

  Future<void> _loadUserFromFirestoreByUid(String uid) async {
    final firestore = ref.read(firebaseFirestoreProvider);

    final doc = await firestore.collection('users').doc(uid).get();

    if (!doc.exists) {
      return;
    }

    final data = doc.data()!;

    final fullName = data['fullName'] ?? '';
    final initials = data['initials'] ?? _buildInitials(fullName);

    state = state.copyWith(
      currentUser: AppUser(
        id: doc.id,
        email: data['email'] ?? '',
        fullName: fullName,
        initials: initials,
        role: _normalizeStoredRole(data['role']),
        memberSince: data['memberSince'] ?? '',
      ),
    );
  }

  /////////////////////////////////////////////////////Cloud Functions para guardar documento (con unlock automático)
  Future<void> saveDocumentAndUnlock({
    required String documentId,
    required String markdown,
    String? category,
    String? parentId,
  }) async {
    final callable = _functions.httpsCallable('saveDocument');

    await callable.call({
      "documentId": documentId,
      "markdown": markdown,
      "releaseLock": true,
      if (category != null) "category": category,
      if (parentId != null) "parentId": parentId,
    });
  }
  /////////////////////////////////////////////////////////////////////////////////////Cloud Function para guardar documento (con unlock automático)

  Future<void> unlockDocument({required String documentId}) async {
    final callable = _functions.httpsCallable('unlockDocument');

    await callable.call({"documentId": documentId});
  }

  Future<void> moveDocumentToFolder({
    required String documentId,
    required String folderId,
    required String category,
  }) async {
    final firestore = ref.read(firebaseFirestoreProvider);
    await firestore.collection('documents').doc(documentId).update({
      'parentId': folderId,
      'category': category,
    });
  }

  Future<void> createFolder({
    required String name,
    required String parentId,
  }) async {
    final firestore = ref.read(firebaseFirestoreProvider);
    final user = _auth.currentUser;

    await firestore.collection('documents').add({
      'title': name,
      'isFolder': true,
      'parentId': parentId,
      'isDeleted': false,
      'createdBy': user?.uid ?? '',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> renameFolder({
    required String folderId,
    required String newName,
  }) async {
    final firestore = ref.read(firebaseFirestoreProvider);
    await firestore.collection('documents').doc(folderId).update({
      'title': newName,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateProfile({
    required String fullName,
    required String email,
  }) async {
    state = state.copyWith(
      currentUser: state.currentUser.copyWith(fullName: fullName, email: email),
    );
  }

  Future<void> bootstrapSession() async {
    final user = _auth.currentUser;
    state = AppSessionState.initial(isAuthenticated: user != null);
  }

  Future<void> signInWithPassword({
    required String email,
    required String password,
  }) async {
    await _auth.signInWithEmailAndPassword(email: email, password: password);
  }

  Future<DocumentDetail> createDocument(
    String name, {
    String parentId = '',
    String category = 'Documentación',
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('Usuario no autenticado');
    }

    final now = Timestamp.now();
    final docRef = FirebaseFirestore.instance.collection('documents').doc();

    const initialVersionLabel = 'v1.0';

    final detail = DocumentDetail(
      id: docRef.id,
      title: name,
      category: category,
      parentId: parentId,
      markdownContent: '# $name\n\nEmpezá a escribir acá.',
      versionLabel: initialVersionLabel,
      createdAt: now,
      createdBy: state.currentUser.fullName,
      updatedAt: now,
      updatedBy: state.currentUser.fullName,
      status: 'Borrador',
      ownerId: user.uid,
      ownerName: state.currentUser.fullName,
    );

    final initialVersionRef = docRef.collection('versions').doc();
    final batch = FirebaseFirestore.instance.batch();

    // ✅ DOCUMENTO PRINCIPAL ALINEADO CON CLOUD FUNCTION
    batch.set(docRef, {
      ...detail.toFirestore(),

      // ✅ versionado consistente
      'versionNumber': 1,
      'versionLabel': initialVersionLabel,
      'currentVersionId': initialVersionRef.id,

      // ✅ LOCK (CRÍTICO)
      'isLocked': false,
      'lockedByUserId': null,
      'lockedByFullName': null,
      'lockedAt': null,

      // ✅ metadata
      'createdByUid': user.uid,
      'updatedByUid': user.uid,
      'isDeleted': false,
    });

    // ✅ PRIMERA VERSION
    batch.set(initialVersionRef, {
      'id': initialVersionRef.id,
      'versionNumber': 1,
      'versionLabel': initialVersionLabel,
      'markdownContent': detail.markdownContent,
      'author': state.currentUser.fullName,
      'authorUid': user.uid,
      'createdAt': now,
    });

    await batch.commit();

    state = state.copyWith(documents: {...state.documents, detail.id: detail});

    return detail;
  }

  Future<DocumentDetail> createDocumentFromMarkdownFile({
    required String name,
    required String markdownContent,
    String parentId = '',
    String category = 'Guías',
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('Usuario no autenticado');

    final now = Timestamp.now();
    final docRef = FirebaseFirestore.instance.collection('documents').doc();

    const initialVersionLabel = 'v1.0';

    final detail = DocumentDetail(
      id: docRef.id,
      title: name,
      category: category,
      parentId: parentId,
      markdownContent: markdownContent,
      versionLabel: initialVersionLabel,
      createdAt: now,
      createdBy: state.currentUser.fullName,
      updatedAt: now,
      updatedBy: state.currentUser.fullName,
      status: 'Borrador',
      ownerId: user.uid,
      ownerName: state.currentUser.fullName,
    );

    final initialVersionRef = docRef.collection('versions').doc();
    final batch = FirebaseFirestore.instance.batch();

    // ✅ DOCUMENTO PRINCIPAL
    batch.set(docRef, {
      ...detail.toFirestore(),

      // ✅ versionado
      'versionNumber': 1,
      'versionLabel': initialVersionLabel,
      'currentVersionId': initialVersionRef.id,

      // ✅ LOCK (CRÍTICO)
      'isLocked': false,
      'lockedByUserId': null,
      'lockedByFullName': null,
      'lockedAt': null,

      // ✅ metadata
      'createdByUid': user.uid,
      'updatedByUid': user.uid,
      'isDeleted': false,
    });

    batch.set(initialVersionRef, {
      'id': initialVersionRef.id,
      'versionNumber': 1,
      'versionLabel': initialVersionLabel,
      'markdownContent': markdownContent,
      'author': state.currentUser.fullName,
      'authorUid': user.uid,
      'createdAt': now,
    });

    await batch.commit();

    state = state.copyWith(documents: {...state.documents, detail.id: detail});

    return detail;
  }
  ////////////////////////////Cloud/////////////////////////////////////
  ///

  Future<void> saveDocument({
    required String documentId,
    required String markdown,
  }) async {
    final callable = _functions.httpsCallable('saveDocument');

    await callable.call({
      "documentId": documentId,
      "markdown": markdown,
      "releaseLock": false,
    });
  }
  ////////////////////////Cloud/////////////////////////////////////////

  Future<void> restoreDocumentVersion({
    required String documentId,
    required String versionId,
  }) async {
    final callable = _functions.httpsCallable('restoreDocumentVersion');

    await callable.call({"documentId": documentId, "versionId": versionId});
  }

  Future<void> lockDocument({required String documentId}) async {
    final callable = _functions.httpsCallable('lockDocument');

    await callable.call({"documentId": documentId});
  }

  Future<void> deleteDocument(String documentId) async {
    final callable = _functions.httpsCallable('deleteDocument');

    await callable.call({"documentId": documentId});
  }

  Future<void> approveReview(String reviewId) async {
    final callable = _functions.httpsCallable('approveReviewRequest');
    try {
      await callable.call(<String, dynamic>{'reviewId': reviewId});
    } on FirebaseFunctionsException catch (e) {
      throw _mapReviewException(e);
    }
  }

  Future<void> rejectReview(String reviewId) async {
    final callable = _functions.httpsCallable('rejectReviewRequest');
    try {
      await callable.call(<String, dynamic>{'reviewId': reviewId});
    } on FirebaseFunctionsException catch (e) {
      throw _mapReviewException(e);
    }
  }

  Exception _mapReviewException(FirebaseFunctionsException e) {
    if (e.code == 'failed-precondition')
      return const ReviewAlreadyPendingException();
    if (e.code == 'permission-denied')
      return Exception('No tenés permisos para esta acción.');
    if (e.code == 'not-found')
      return Exception('La review o el documento ya no existen.');
    return Exception(e.message ?? 'No pudimos completar la acción.');
  }

  Future<void> logout() async {
    await _auth.signOut();
    state = AppSessionState.initial(isAuthenticated: false);
  }

  Future<void> sendDocumentToReview(String documentId) async {
    final callable = _functions.httpsCallable('sendDocumentToReview');

    await callable.call({"documentId": documentId});
  }

  bool get isCurrentUserAdmin => state.currentUser.role.isAdminRole;

  Future<void> assignUserRole({
    required String userId,
    required UserRole role,
  }) async {
    if (!isCurrentUserAdmin) {
      throw Exception('Solo un administrador puede cambiar roles.');
    }

    final authUser = _auth.currentUser;
    if (authUser == null) {
      throw Exception('Usuario no autenticado.');
    }

    final callable = _functions.httpsCallable('setUserRole');

    try {
      await callable.call(<String, dynamic>{'uid': userId, 'role': role.value});
    } on FirebaseFunctionsException catch (error, stackTrace) {
      debugPrint(
        'setUserRole failed '
        'code=${error.code} message=${error.message} details=${error.details}',
      );
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    } catch (error, stackTrace) {
      debugPrint('setUserRole failed error=$error');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }

    if (state.currentUser.id == userId) {
      state = state.copyWith(
        currentUser: state.currentUser.copyWith(role: role.value),
      );
    }
  }
}

final appSessionProvider =
    NotifierProvider<AppSessionController, AppSessionState>(
      AppSessionController.new,
    );

final documentDetailProvider =
    FutureProvider.family<
      DocumentDetail,
      ({String id, UiStateVariant variant})
    >((ref, args) {
      final session = ref.watch(appSessionProvider);
      return resolveMockState(
        variant: args.variant,
        success: () => session.documents[args.id] ?? MockData.documentDetail,
        empty: () => session.documents[args.id] ?? MockData.documentDetail,
      );
    });

final editableDocumentProvider =
    FutureProvider.family<
      DocumentDetail,
      ({String id, UiStateVariant variant})
    >((ref, args) {
      final session = ref.watch(appSessionProvider);
      return resolveMockState(
        variant: args.variant,
        success: () => session.documents[args.id] ?? MockData.documentDetail,
        empty: () => session.documents[args.id] ?? MockData.documentDetail,
      );
    });

final versionsProvider =
    FutureProvider.family<
      List<DocumentVersion>,
      ({String id, UiStateVariant variant})
    >((ref, args) {
      final session = ref.watch(appSessionProvider);
      return resolveMockState(
        variant: args.variant,
        success: () => session.documentVersions[args.id] ?? const [],
        empty: () => const [],
      );
    });

final reviewDetailProvider =
    Provider.family<
      AsyncValue<ReviewRequest>,
      ({String id, UiStateVariant variant})
    >((ref, args) {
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
    });
////////////////////////////////////////////////////////////////////
///
/////////////////////////////////////////////////////////////////

final settingsItemsProvider =
    FutureProvider.family<List<SettingsItem>, UiStateVariant>((ref, variant) {
      final session = ref.watch(appSessionProvider);
      return resolveMockState(
        variant: variant,
        success: () => session.settings,
        empty: () => const [],
      );
    });

final pendingReviewProvider =
    Provider.family<AsyncValue<List<ReviewRequest>>, UiStateVariant>((ref, _) {
      return ref
          .watch(firestoreReviewsStreamProvider)
          .whenData(
            (all) => all.where((r) => r.status == 'Pendiente').toList(),
          );
    });

final approvedReviewProvider =
    Provider.family<AsyncValue<List<ReviewRequest>>, UiStateVariant>((ref, _) {
      return ref
          .watch(firestoreReviewsStreamProvider)
          .whenData((all) => all.where((r) => r.status == 'Aprobada').toList());
    });

final rejectedReviewProvider =
    Provider.family<AsyncValue<List<ReviewRequest>>, UiStateVariant>((ref, _) {
      return ref
          .watch(firestoreReviewsStreamProvider)
          .whenData(
            (all) => all.where((r) => r.status == 'Rechazada').toList(),
          );
    });

final submittedReviewProvider =
    Provider.family<AsyncValue<List<ReviewRequest>>, UiStateVariant>((ref, _) {
      return ref
          .watch(firestoreReviewsStreamProvider)
          .whenData(
            (all) => all.where((r) => r.status == 'Pendiente').toList(),
          );
    });

final completedReviewProvider =
    Provider.family<AsyncValue<List<ReviewRequest>>, UiStateVariant>((ref, _) {
      return ref
          .watch(firestoreReviewsStreamProvider)
          .whenData(
            (all) => all.where((r) => r.status != 'Pendiente').toList(),
          );
    });

final rolesProvider =
    FutureProvider.family<List<RolePermission>, UiStateVariant>((ref, variant) {
      final session = ref.watch(appSessionProvider);
      return resolveMockState(
        variant: variant,
        success: () => session.roles,
        empty: () => const [],
      );
    });

final usersProvider = StreamProvider<List<AppUser>>((ref) {
  final firestore = ref.read(firebaseFirestoreProvider);

  return firestore.collection('users').snapshots().map((snapshot) {
    return snapshot.docs.map((doc) {
      final data = doc.data();
      final fullName = (data['fullName'] ?? '').toString();

      return AppUser(
        id: doc.id,
        email: (data['email'] ?? '').toString(),
        fullName: fullName,
        initials: (data['initials'] ?? _buildInitials(fullName)).toString(),
        role: _normalizeStoredRole(data['role']),
        memberSince: (data['memberSince'] ?? '').toString(),
      );
    }).toList()..sort(
      (a, b) => a.fullName.toLowerCase().compareTo(b.fullName.toLowerCase()),
    );
  });
});

final profileProvider = FutureProvider.family<AppUser, UiStateVariant>((
  ref,
  variant,
) {
  final session = ref.watch(appSessionProvider);

  return resolveMockState<AppUser>(
    variant: variant,
    success: () => session.currentUser,
    empty: () => session.currentUser,
  );
});

final dashboardActionsProvider =
    FutureProvider.family<List<DashboardItem>, UiStateVariant>((ref, variant) {
      final session = ref.watch(appSessionProvider);

      return resolveMockState<List<DashboardItem>>(
        variant: variant,
        success: () => session.dashboardActions,
        empty: () => const <DashboardItem>[],
      );
    });

final recentDocumentsProvider =
    FutureProvider.family<List<DocumentNode>, UiStateVariant>((ref, variant) {
      final session = ref.watch(appSessionProvider);

      return resolveMockState<List<DocumentNode>>(
        variant: variant,
        success: () => session.recentDocuments,
        empty: () => const <DocumentNode>[],
      );
    });

final documentListingProvider =
    FutureProvider.family<List<DocumentNode>, UiStateVariant>((ref, variant) {
      final session = ref.watch(appSessionProvider);

      return resolveMockState<List<DocumentNode>>(
        variant: variant,
        success: () => session.documentListing,
        empty: () => const <DocumentNode>[],
      );
    });

final firestoreDocumentListingProvider = StreamProvider<List<DocumentNode>>((
  ref,
) {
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
            parentId: data['parentId'],
            path: data['category'] ?? 'Documentación',
            updatedAt: _formatTimestamp(data['updatedAt']),
            createdBy: data['createdBy'] as String?,
          );
        }).toList();
      });
});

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

ReviewRequest _reviewFromDoc(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
  final data = doc.data();
  return ReviewRequest(
    id: doc.id,
    documentId: (data['documentId'] as String?) ?? '',
    documentName: (data['documentName'] as String?) ?? '',
    requestedBy: (data['requestedByFullName'] as String?) ?? '',
    timeLabel: _formatTimestamp(data['createdAt'] as Timestamp?),
    status: (data['status'] as String?) ?? '',
  );
}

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

String _formatTimestamp(Timestamp? timestamp) {
  if (timestamp == null) return '';

  final date = timestamp.toDate();

  final String day = date.day.toString();
  final String month = date.month.toString();
  final String year = date.year.toString();

  final String hour = date.hour.toString().padLeft(2, '0');
  final String minute = date.minute.toString().padLeft(2, '0');

  return '$day/$month/$year $hour:$minute';
}

final recentDocumentsFirestoreProvider = StreamProvider<List<DocumentNode>>((
  ref,
) {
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

          final formattedDate = _formatTimestamp(data['updatedAt']);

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

final firestoreSearchProvider =
    FutureProvider.family<List<SearchResultItem>, String>((ref, query) async {
      final firestore = ref.read(firebaseFirestoreProvider);

      final normalizedQuery = query.trim().toLowerCase();
      if (normalizedQuery.isEmpty) {
        return [];
      }

      final snap = await firestore
          .collection('documents')
          .where('isDeleted', isEqualTo: false)
          .get();

      final Map<String, String> userCache = {};

      return Future.wait(
        snap.docs
            .where((doc) {
              final title = (doc.data()['title'] ?? '')
                  .toString()
                  .toLowerCase();
              return title.contains(normalizedQuery);
            })
            .map((doc) async {
              final data = doc.data();

              final String? updatedByUid = data['updatedByUid'];
              String updatedByName = '';

              if (updatedByUid != null && updatedByUid.isNotEmpty) {
                if (userCache.containsKey(updatedByUid)) {
                  updatedByName = userCache[updatedByUid]!;
                } else {
                  final userSnap = await firestore
                      .collection('users')
                      .doc(updatedByUid)
                      .get();

                  if (userSnap.exists) {
                    updatedByName =
                        userSnap.data()?['fullName'] as String? ?? '';
                    userCache[updatedByUid] = updatedByName;
                  }
                }
              }

              final timestamp = data['updatedAt'] as Timestamp?;
              final formattedDate = _formatTimestamp(timestamp);

              final updatedLabel = updatedByName.isNotEmpty
                  ? 'Actualizado el $formattedDate - por $updatedByName'
                  : 'Actualizado el $formattedDate';

              final lockedAt = (data['lockedAt'] as Timestamp?)?.toDate();

              final documentNode = DocumentNode(
                id: doc.id,
                name: data['title'] ?? 'Sin título',
                path: data['category'] != null
                    ? 'En ${data['category']}'
                    : 'Documentación',
                isFolder: false,
                updatedAt: updatedLabel,
                updatedAtRaw: data['updatedAt'] as Timestamp?,
                isLocked: data['isLocked'] ?? false,
                lockedAt: lockedAt,
                lockedByUserId: data['lockedByUserId'],
                lockedByFullName: data['lockedByFullName'],
              );

              return SearchResultItem(doc: documentNode);
            }),
      );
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
