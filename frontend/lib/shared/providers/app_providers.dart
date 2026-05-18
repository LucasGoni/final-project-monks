import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monk_doc/core/utils/mock_async.dart';
import 'package:monk_doc/shared/enums/ui_state_variant.dart';
import 'package:monk_doc/shared/mocks/mock_data.dart';
import 'package:monk_doc/shared/models/app_user.dart';
import 'package:monk_doc/shared/models/dashboard_item.dart';
import 'package:monk_doc/shared/models/document_detail.dart';
import 'package:monk_doc/shared/models/document_node.dart';
import 'package:monk_doc/shared/models/document_version.dart';
import 'package:monk_doc/shared/models/review_comment.dart';
import 'package:monk_doc/shared/models/review_request.dart';
import 'package:monk_doc/shared/models/role_permission.dart';
import 'package:monk_doc/shared/models/search_result_item.dart';
import 'package:monk_doc/shared/models/settings_item.dart';


/// ======================================================================
/// Firebase providers
/// ======================================================================

final firebaseAuthProvider = Provider<FirebaseAuth>((ref) {
  return FirebaseAuth.instance;
});

final firebaseFirestoreProvider = Provider<FirebaseFirestore>((ref) {
  return FirebaseFirestore.instance;
});

/// ======================================================================
/// AppSessionState
/// ======================================================================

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
      documents: {
        MockData.documentDetail.id: MockData.documentDetail,
      },
      documentVersions: {
        MockData.documentDetail.id: MockData.versions,
      },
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
/// ========================================================================================================
/// AppSessionController
/// ========================================================================================================

class AppSessionController extends Notifier<AppSessionState> {
  FirebaseAuth get _auth => ref.read(firebaseAuthProvider);

  StreamSubscription<User?>? _authSub;

  @override
  AppSessionState build() {
    // ✅ Escuchar cambios reales de Firebase Auth
    _authSub = _auth.authStateChanges().listen(_onAuthChanged);

    // ✅ Limpieza correcta en Riverpod Notifier
    ref.onDispose(() {
      _authSub?.cancel();
    });

    // Estado neutro inicial
    return AppSessionState.initial(isAuthenticated: false);
  }

  String _buildVersionLabel(int versionNumber) {
    return 'v$versionNumber.0';
  }

  int _resolveCurrentVersionNumber(Map<String, dynamic> data) {
    final rawVersionNumber = data['versionNumber'];
    if (rawVersionNumber is int && rawVersionNumber > 0) {
      return rawVersionNumber;
    }

    final rawLabel = (data['versionLabel'] as String? ?? '').trim();
    final match = RegExp(r'^v(\d+)').firstMatch(rawLabel);
    return int.tryParse(match?.group(1) ?? '') ?? 1;
  }

  Future<void> _saveDocumentRevision({
    required String documentId,
    required String markdown,
    required bool releaseLock,
    bool failIfLockedByOther = false,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('Usuario no autenticado');
    }

    final firestore = ref.read(firebaseFirestoreProvider);
    final now = Timestamp.now();
    final docRef = firestore.collection('documents').doc(documentId);
    final versionRef = docRef.collection('versions').doc();

    await firestore.runTransaction((tx) async {
      final snap = await tx.get(docRef);
      final data = snap.data();

      if (data == null) {
        throw Exception('Documento no encontrado');
      }

    
final lockedAt =
    (data['lockedAt'] as Timestamp?)?.toDate();

final isExpired = lockedAt != null &&
    DateTime.now().difference(lockedAt) >
        const Duration(hours: 1);

if ((releaseLock || failIfLockedByOther) &&
    data['isLocked'] == true &&
    !isExpired &&
    data['lockedByUserId'] != user.uid) {
  throw Exception('Documento en edición');
}


      final nextVersionNumber =
          _resolveCurrentVersionNumber(data) + 1;
      final nextVersionLabel = _buildVersionLabel(nextVersionNumber);

      tx.set(versionRef, {
        'id': versionRef.id,
        'versionNumber': nextVersionNumber,
        'versionLabel': nextVersionLabel,
        'markdownContent': markdown,
        'author': state.currentUser.fullName,
        'authorUid': user.uid,
        'createdAt': now,
      });

      tx.update(docRef, {
        'markdownContent': markdown,
        'updatedAt': now,
        'updatedBy': state.currentUser.fullName,
        'updatedByUid': user.uid,
        'versionNumber': nextVersionNumber,
        'versionLabel': nextVersionLabel,
        'currentVersionId': versionRef.id,
        if (releaseLock) ...{
          'isLocked': false,
          'lockedByUserId': null,
          'lockedByFullName': null,
          'lockedAt': null,
        },
      });
    });

    final current = state.documents[documentId];
    if (current != null) {
      final currentVersionNumber =
          int.tryParse(
            current.versionLabel
                .replaceFirst('v', '')
                .split('.')
                .first,
          ) ??
          1;
      final nextVersionNumber = currentVersionNumber + 1;
      final versionLabel = _buildVersionLabel(nextVersionNumber);

      state = state.copyWith(
        documents: {
          ...state.documents,
          documentId: current.copyWith(
            markdownContent: markdown,
            updatedAt: now,
            updatedBy: state.currentUser.fullName,
            versionLabel: versionLabel,
            isLocked: releaseLock ? false : current.isLocked,
            lockedByUserId:
                releaseLock ? null : current.lockedByUserId,
            lockedByFullName:
                releaseLock ? null : current.lockedByFullName,
            lockedAt: releaseLock ? null : current.lockedAt,
          ),
        },
      );
    }
  }

  /// ------------------------------------------------------------------
  /// /// ------------------------------------------------------------
/// 📦 Mover documento a carpeta
/// ------------------------------------------------------------
Future<void> moveDocumentToFolder({
  required String documentId,
  required String folderId,
}) async {
  final firestore = ref.read(firebaseFirestoreProvider);
  final now = Timestamp.now();

  await firestore
      .collection('documents')
      .doc(documentId)
      .set(
    {
      'parentId': folderId,
      'updatedAt': now,
    },
    SetOptions(merge: true),
  );
}
  /// ------------------------------------------------------------------
/// 📁 Crear carpeta (Firestore real)
/// ------------------------------------------------------------------
Future<void> createFolder({
  required String name,
  required String parentId,
}) async {
  final user = _auth.currentUser;
  if (user == null) {
    throw Exception('Usuario no autenticado');
  }

  final firestore = ref.read(firebaseFirestoreProvider);
  final now = Timestamp.now();

  await firestore.collection('documents').add({
    'title': name,
    'isFolder': true,
    'parentId': parentId,
    'createdAt': now,
    'updatedAt': now,
    'isDeleted': false,
    'createdByUid': user.uid,
  });
}

////////////////////////////////////////////////////////////////////////
////helper de bloqueo de edición (si el documento está bloqueado por otro usuario y el bloqueo no expiró, no se puede editar)
bool _hasLockExpired(DateTime? lockedAt) {
  if (lockedAt == null) return false;
  return DateTime.now().difference(lockedAt) >
      const Duration(hours: 1);
}

///////////////////////////////////////////////////////////////////////////
///
/// 🔓 Desbloquear documento respetando reglas de negocio
Future<void> unlockDocument({
  required String documentId,
}) async {
  final firestore = ref.read(firebaseFirestoreProvider);
  final user = _auth.currentUser;

  if (user == null) {
    throw Exception('Usuario no autenticado');
  }

  final docRef = firestore.collection('documents').doc(documentId);

  await firestore.runTransaction((tx) async {
    final snap = await tx.get(docRef);
    final data = snap.data();

    if (data == null) {
      throw Exception('Documento no encontrado');
    }

    final isLocked = data['isLocked'] == true;
    if (!isLocked) return;

    final lockedBy = data['lockedByUserId'] as String?;
    final lockedAt =
        (data['lockedAt'] as Timestamp?)?.toDate();

    final isOwner = lockedBy == user.uid;

    // ⚠️ El rol del usuario viene del AppSessionState
    final role = state.currentUser.role;
    final isAdmin = role == 'admin';

    final expired = _hasLockExpired(lockedAt);

    // 🚫 Validación FINAL de permisos
    if (!isOwner && !(isAdmin && expired)) {
      throw Exception('No autorizado para desbloquear');
    }

    tx.update(docRef, {
      'isLocked': false,
      'lockedByUserId': null,
      'lockedByFullName': null,
      'lockedAt': null,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  });
}



Future<void> saveDocumentAndUnlock({
  required String documentId,
  required String markdown,
}) async {
  await _saveDocumentRevision(
    documentId: documentId,
    markdown: markdown,
    releaseLock: true,
  );
}

///////////////////////////////////////////////////////////////////////////
Future<int> countFolderChildren(String folderId) async {
  final firestore = ref.read(firebaseFirestoreProvider);

  final snapshot = await firestore
      .collection('documents')
      .where('isDeleted', isEqualTo: false)
      .where('parentId', isEqualTo: folderId)
      .count()
      .get();

  return snapshot.count ?? 0;
}

Future<void> deleteFolderAndMoveChildrenToRoot(String folderId) async {
  final firestore = ref.read(firebaseFirestoreProvider);
  final now = Timestamp.now();

  final childrenSnapshot = await firestore
      .collection('documents')
      .where('isDeleted', isEqualTo: false)
      .where('parentId', isEqualTo: folderId)
      .get();

  final batch = firestore.batch();

  // Mover documentos hijos a raíz
  for (final doc in childrenSnapshot.docs) {
    batch.update(doc.reference, {
      'parentId': '',
      'updatedAt': now,
    });
  }

  // Soft delete de la carpeta
  final folderRef = firestore.collection('documents').doc(folderId);
  batch.update(folderRef, {
    'isDeleted': true,
    'updatedAt': now,
  });

  await batch.commit();
}


///////////////////////////////////////////////
/// ------------------------------------------------------------------
/// Renombrar carpeta (Firestore real)
Future<void> renameFolder({
  required String folderId,
  required String newName,
}) async {
  final firestore = ref.read(firebaseFirestoreProvider);
  await firestore.collection('documents').doc(folderId).set(
    {
      'title': newName,
      'updatedAt': Timestamp.now(),
    },
    SetOptions(merge: true),
  );
}

 /// ------------------------------------------------------------------
/// Sincroniza FirebaseAuth -> AppSessionState
/// ------------------------------------------------------------------
void _onAuthChanged(User? user) {
  if (user == null) {
    state = AppSessionState.initial(isAuthenticated: false);
    return;
  }

  // Poblar inmediatamente con datos de Firebase Auth (Google provee displayName)
  state = state.copyWith(
    isAuthenticated: true,
    currentUser: AppUser(
      id: user.uid,
      email: user.email ?? '',
      fullName: user.displayName ?? '',
      initials: _computeInitials(user.displayName ?? ''),
      role: '',
      memberSince: '',
    ),
  );

  // Enriquecer con datos de Firestore si el doc /users/{uid} existe
  _loadUserFromFirestoreByUid(user.uid);
}

/// ------------------------------------------------------------------
/// Cargar usuario real desde Firestore usando UID
/// ------------------------------------------------------------------
Future<void> _loadUserFromFirestoreByUid(String uid) async {
  final firestore = ref.read(firebaseFirestoreProvider);

  final doc = await firestore
      .collection('users')
      .doc(uid)
      .get();

  if (!doc.exists) {
    // Usuario autenticado pero no registrado en /users
    return;
  }

  final data = doc.data()!;

  final fullName = data['fullName'] ?? '';
  final initials =
      data['initials'] ?? _computeInitials(fullName);

  state = state.copyWith(
    currentUser: AppUser(
      id: doc.id,
      email: data['email'] ?? '',
      fullName: fullName,
      initials: initials,
      role: data['role'] ?? '',
      memberSince: data['memberSince'] ?? '',
    ),
  );
}

/// ------------------------------------------------------------------
/// Helper para iniciales
/// ------------------------------------------------------------------
String _computeInitials(String fullName) {
  final parts = fullName.trim().split(' ');
  if (parts.isEmpty || parts.first.isEmpty) return '';
  if (parts.length == 1) {
    return parts.first[0].toUpperCase();
  }
  return (parts[0][0] + parts[1][0]).toUpperCase();
}



  /// --------------------------------------------------------------------------------------------------------------------------------------------------<<<<<<<<<<<<<<<
  /// Actualiza el perfil del usuario (mock)
  /// ------------------------------------------------------------------
  Future<void> updateProfile({
    required String fullName,
    required String email,
  }) async {
    state = state.copyWith(
      currentUser: state.currentUser.copyWith(
        fullName: fullName,
        email: email,
      ),
    );
  }

  /// ------------------------------------------------------------------
  /// Inicializa la sesión (compatibilidad con Splash)
  /// ------------------------------------------------------------------
  Future<void> bootstrapSession() async {
    final user = _auth.currentUser;
    state = AppSessionState.initial(isAuthenticated: user != null);
  }



// ------------------------------------------------------------------
/// Login por email validado en Firestore (sin contraseña)
/// ------------------------------------------------------------------
Future<void> loginWithAllowedEmail(String email) async {
  final firestore = ref.read(firebaseFirestoreProvider);
  final auth = ref.read(firebaseAuthProvider);

  // 1️⃣ Verificar allow‑list (colección users)
  final snap = await firestore
      .collection('users')
      .where('email', isEqualTo: email)
      .limit(1)
      .get();

  if (snap.docs.isEmpty) {
    throw Exception('Email no autorizado');
  }

  final data = snap.docs.first.data();
  final fullName = data['fullName'] as String? ?? email;

  // 2️⃣ Login anónimo en Firebase Auth
  final credential = await auth.signInAnonymously();
  final anonUid = credential.user!.uid;

  // 3️⃣ Persistir perfil en /users/{anonUid} para que _loadUserFromFirestoreByUid
  //    funcione en recargas de página (el UID anónimo no tiene doc previo)
  await firestore.collection('users').doc(anonUid).set(
    {
      'email': email,
      'fullName': fullName,
      'initials': _computeInitials(fullName),
      'role': data['role'] ?? '',
      'memberSince': data['memberSince'] ?? '',
    },
    SetOptions(merge: true),
  );

  // 4️⃣ Reflejar identidad en AppSessionState (UX inmediata)
  state = state.copyWith(
    isAuthenticated: true,
    currentUser: state.currentUser.copyWith(
      email: email,
      fullName: fullName,
    ),
  );
}



/// ------------------------------------------------------------------
  /// Crear documento (Firestore real)
  /// ------------------------------------------------------------------
Future<DocumentDetail> createDocument(
  String name, {
  String parentId = '', // ✅ default = raíz
}) async {
  final user = _auth.currentUser;
  if (user == null) {
    throw Exception('Usuario no autenticado');
  }

  final now = Timestamp.now();
  final docRef =
      FirebaseFirestore.instance.collection('documents').doc();

  final detail = DocumentDetail(
    id: docRef.id,
    title: name,
    category: 'Guías',
    parentId: parentId, // ✅ CAMBIO CLAVE
    markdownContent: '# $name\n\nEmpezá a escribir acá.',
    versionLabel: 'v1.0',
    createdAt: now,
    createdBy: state.currentUser.fullName,
    updatedAt: now,
    updatedBy: state.currentUser.fullName,
    status: 'Borrador',
    ownerId: user.uid,
    ownerName: state.currentUser.fullName,
  );

  final initialVersionRef = docRef.collection('versions').doc();
  final initialVersionLabel = _buildVersionLabel(1);
  final batch = FirebaseFirestore.instance.batch();

  batch.set(docRef, {
    ...detail.copyWith(versionLabel: initialVersionLabel).toFirestore(),
    'createdByUid': user.uid,
    'updatedByUid': user.uid,
    'isDeleted': false,
    'versionNumber': 1,
    'currentVersionId': initialVersionRef.id,
  });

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

  // ✅ NO TOQUES ESTE CACHE
  state = state.copyWith(
    documents: {
      ...state.documents,
      detail.id: detail.copyWith(versionLabel: initialVersionLabel),
    },
  );

  return detail;
}

  Future<DocumentDetail> createDocumentFromMarkdownFile({
    required String name,
    required String markdownContent,
    String parentId = '',
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('Usuario no autenticado');

    final now = Timestamp.now();
    final docRef =
        FirebaseFirestore.instance.collection('documents').doc();

    final detail = DocumentDetail(
      id: docRef.id,
      title: name,
      category: 'Guías',
      parentId: parentId,
      markdownContent: markdownContent,
      versionLabel: 'v1.0',
      createdAt: now,
      createdBy: state.currentUser.fullName,
      updatedAt: now,
      updatedBy: state.currentUser.fullName,
      status: 'Borrador',
      ownerId: user.uid,
      ownerName: state.currentUser.fullName,
    );

    final initialVersionRef = docRef.collection('versions').doc();
    final initialVersionLabel = _buildVersionLabel(1);
    final batch = FirebaseFirestore.instance.batch();

    batch.set(docRef, {
      ...detail.copyWith(versionLabel: initialVersionLabel).toFirestore(),
      'createdByUid': user.uid,
      'updatedByUid': user.uid,
      'isDeleted': false,
      'versionNumber': 1,
      'currentVersionId': initialVersionRef.id,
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

    state = state.copyWith(
      documents: {
        ...state.documents,
        detail.id: detail.copyWith(versionLabel: initialVersionLabel),
      },
    );

    return detail;
  }

  /// ------------------------------------------------------------------
  /// Guardar documento (Firestore real)
  /// ------------------------------------------------------------------
  Future<void> saveDocument({
    required String documentId,
    required String markdown,
  }) async {
    await _saveDocumentRevision(
      documentId: documentId,
      markdown: markdown,
      releaseLock: false,
    );
  }

  Future<void> restoreDocumentVersion({
    required String documentId,
    required String versionId,
  }) async {
    final firestore = ref.read(firebaseFirestoreProvider);
    final versionSnap = await firestore
        .collection('documents')
        .doc(documentId)
        .collection('versions')
        .doc(versionId)
        .get();

    if (!versionSnap.exists) {
      throw Exception('Versión no encontrada');
    }

    final markdown =
        versionSnap.data()?['markdownContent'] as String? ?? '';
    if (markdown.trim().isEmpty) {
      throw Exception('La versión no tiene contenido para restaurar');
    }

    await _saveDocumentRevision(
      documentId: documentId,
      markdown: markdown,
      releaseLock: false,
      failIfLockedByOther: true,
    );
  }

  /// ------------------------------------------------------------------
/// 🔒 Bloquear documento para edición colaborativa
/// ------------------------------------------------------------------
Future<void> lockDocument({
  required String documentId,
  required String userId,
  required String fullName,
}) async {
  final firestore = ref.read(firebaseFirestoreProvider);
  final docRef = firestore.collection('documents').doc(documentId);

  await firestore.runTransaction((tx) async {
    final snap = await tx.get(docRef);
    final data = snap.data();

    if (data == null) {
      throw Exception('Documento no encontrado');
    }

    if (data['isLocked'] == true &&
        data['lockedByUserId'] != userId) {
      throw Exception('Documento en edición');
    }

    tx.update(docRef, {
      'isLocked': true,
      'lockedByUserId': userId,
      'lockedByFullName': fullName,
      'lockedAt': FieldValue.serverTimestamp(),
    });
  });
}
  /// ------------------------------------------------------------------
  /// Crear carpeta (mock)
  /// ------------------------------------------------------------------
 /* Future<void> createFolder(String name) async {
    final id = 'folder-${DateTime.now().millisecondsSinceEpoch}';

    final folder = DocumentNode(
      id: id,
      name: name,
      isFolder: true,
      parentId: null,
      path: name,
      updatedAt: 'Recién',
    );

    state = state.copyWith(
      documentTree: [...state.documentTree, folder],
      documentListing: [...state.documentListing, folder],
    );
  }
*/

  /// ------------------------------------------------------------------
  ///Delete document (Eliminacion logica)
  /// ------------------------------------------------------------------
  /// 
Future<void> deleteDocument(String documentId) async {
  final user = _auth.currentUser;
  if (user == null) return;

  await FirebaseFirestore.instance
      .collection('documents')
      .doc(documentId)
      .set(
    {
      // eliminación lógica
      'isDeleted': true,

      // auditoría
      'deletedBy': user.uid,
      'deletedAt': FieldValue.serverTimestamp(),

      // actualización general
      'updatedAt': FieldValue.serverTimestamp(),
    },
    SetOptions(merge: true),
  );

  // limpieza local mínima (mock-safe)
  if (state.documents.containsKey(documentId)) {
    final updated = Map<String, DocumentDetail>.from(state.documents);
    updated.remove(documentId);

    state = state.copyWith(
      documents: updated,
    );
  }
}

  /// ------------------------------------------------------------------
  /// Aprobar revisión (mock)
  /// ------------------------------------------------------------------
  Future<void> approveReview(String reviewId) async {
    final review = state.pendingReviews.firstWhere(
      (r) => r.id == reviewId,
      orElse: () => const ReviewRequest(
        id: 'empty',
        documentName: '',
        requestedBy: '',
        timeLabel: '',
        status: '',
        comments: <ReviewComment>[],
      ),
    );

    if (review.id == 'empty') return;

    state = state.copyWith(
      pendingReviews:
          state.pendingReviews.where((r) => r.id != reviewId).toList(),
      completedReviews: [
        review.copyWith(status: 'Aprobada', timeLabel: 'Hace instantes'),
        ...state.completedReviews,
      ],
    );
  }

  /// ------------------------------------------------------------------
  /// Rechazar revisión (mock)
  /// ------------------------------------------------------------------

  /// ------------------------------------------------------------------
  /// Rechazar revisión (mock / estado local)
  /// ------------------------------------------------------------------
  Future<void> rejectReview(String reviewId) async {
    final review = state.pendingReviews.firstWhere(
      (r) => r.id == reviewId,
      orElse: () => const ReviewRequest(
        id: 'empty',
        documentName: '',
        requestedBy: '',
        timeLabel: '',
        status: '',
        comments: <ReviewComment>[],
      ),
    );

    if (review.id == 'empty') return;

    state = state.copyWith(
      pendingReviews:
          state.pendingReviews.where((r) => r.id != reviewId).toList(),
      completedReviews: [
        review.copyWith(
          status: 'Rechazada',
          timeLabel: 'Hace instantes',
        ),
        ...state.completedReviews,
      ],
    );
  }


  /// ------------------------------------------------------------------
  /// Logout (Firebase + reset)
  /// ------------------------------------------------------------------
  Future<void> logout() async {
    await _auth.signOut();
    state = AppSessionState.initial(isAuthenticated: false);
  }

  /// ------------------------------------------------------------------
  /// Enviar documento a revisión (mock)
  /// ------------------------------------------------------------------
  Future<void> sendDocumentToReview(String documentId) async {
    final document = state.documents[documentId];
    if (document == null) return;

    final review = ReviewRequest(
      id: 'review-${DateTime.now().millisecondsSinceEpoch}',
      documentName: document.title,
      requestedBy: state.currentUser.fullName,
      timeLabel: 'Recién',
      status: 'Pendiente',
      comments: const <ReviewComment>[],
    );

    state = state.copyWith(
      pendingReviews: [
        review,
        ...state.pendingReviews,
      ],
    );
  }
}




















/// ====================================================================== ======================================================================*************************
/// PROVIDERS PÚBLICOS
/// ======================================================================

final appSessionProvider =
    NotifierProvider<AppSessionController, AppSessionState>(
  AppSessionController.new,
);

final documentDetailProvider =
    FutureProvider.family<DocumentDetail, ({String id, UiStateVariant variant})>(
  (ref, args) {
    final session = ref.watch(appSessionProvider);
    return resolveMockState(
      variant: args.variant,
      success: () => session.documents[args.id] ?? MockData.documentDetail,
      empty: () => session.documents[args.id] ?? MockData.documentDetail,
    );
  },
);

final editableDocumentProvider =
    FutureProvider.family<DocumentDetail, ({String id, UiStateVariant variant})>(
  (ref, args) {
    final session = ref.watch(appSessionProvider);
    return resolveMockState(
      variant: args.variant,
      success: () => session.documents[args.id] ?? MockData.documentDetail,
      empty: () => session.documents[args.id] ?? MockData.documentDetail,
    );
  },
);

final versionsProvider =
    FutureProvider.family<List<DocumentVersion>,
        ({String id, UiStateVariant variant})>((ref, args) {
  final session = ref.watch(appSessionProvider);
  return resolveMockState(
    variant: args.variant,
    success: () => session.documentVersions[args.id] ?? const [],
    empty: () => const [],
  );
});

final reviewDetailProvider =
    FutureProvider.family<ReviewRequest,
        ({String id, UiStateVariant variant})>((ref, args) {
  final session = ref.watch(appSessionProvider);
  return resolveMockState(
    variant: args.variant,
    success: () {
      final all = [
        ...session.pendingReviews,
        ...session.submittedReviews,
        ...session.completedReviews,
      ];
      return all.firstWhere(
        (r) => r.id == args.id,
        orElse: () => const ReviewRequest(
          id: 'empty',
          documentName: 'Documento no disponible',
          requestedBy: '-',
          timeLabel: '',
          status: '',
          comments: <ReviewComment>[],
        ),
      );
    },
    empty: () => const ReviewRequest(
      id: 'empty',
      documentName: 'Documento no disponible',
      requestedBy: '-',
      timeLabel: '',
      status: '',
      comments: <ReviewComment>[],
    ),
  );
});

final settingsItemsProvider =
    FutureProvider.family<List<SettingsItem>, UiStateVariant>(
  (ref, variant) {
    final session = ref.watch(appSessionProvider);
    return resolveMockState(
      variant: variant,
      success: () => session.settings,
      empty: () => const [],
    );
  },
);



final pendingReviewProvider =
    FutureProvider.family<List<ReviewRequest>, UiStateVariant>(
  (ref, variant) {
    final session = ref.watch(appSessionProvider);
    return resolveMockState(
      variant: variant,
      success: () => session.pendingReviews,
      empty: () => const [],
    );
  },
);

final submittedReviewProvider =
    FutureProvider.family<List<ReviewRequest>, UiStateVariant>(
  (ref, variant) {
    final session = ref.watch(appSessionProvider);
    return resolveMockState(
      variant: variant,
      success: () => session.submittedReviews,
      empty: () => const [],
    );
  },
);

final completedReviewProvider =
    FutureProvider.family<List<ReviewRequest>, UiStateVariant>(
  (ref, variant) {
    final session = ref.watch(appSessionProvider);
    return resolveMockState(
      variant: variant,
      success: () => session.completedReviews,
      empty: () => const [],
    );
  },
);

final rolesProvider =
    FutureProvider.family<List<RolePermission>, UiStateVariant>(
  (ref, variant) {
    final session = ref.watch(appSessionProvider);
    return resolveMockState(
      variant: variant,
      success: () => session.roles,
      empty: () => const [],
    );
  },
);

/// ---------------------------------------------------------------------------
/// Perfil del usuario actual
/// ---------------------------------------------------------------------------
final profileProvider =
    FutureProvider.family<AppUser, UiStateVariant>(
  (ref, variant) {
    final session = ref.watch(appSessionProvider);

    return resolveMockState<AppUser>(
      variant: variant,
      success: () => session.currentUser,
      empty: () => session.currentUser,
    );
  },
);

/// ---------------------------------------------------------------------------
/// Acciones rápidas del dashboard
/// ---------------------------------------------------------------------------
final dashboardActionsProvider =
    FutureProvider.family<List<DashboardItem>, UiStateVariant>(
  (ref, variant) {
    final session = ref.watch(appSessionProvider);

    return resolveMockState<List<DashboardItem>>(
      variant: variant,
      success: () => session.dashboardActions,
      empty: () => const <DashboardItem>[],
    );
  },
);

///////////////
///
/// ---------------------------------------------------------------------------
/// Documentos recientes
/// ---------------------------------------------------------------------------
final recentDocumentsProvider =
    FutureProvider.family<List<DocumentNode>, UiStateVariant>(
  (ref, variant) {
    final session = ref.watch(appSessionProvider);

    return resolveMockState<List<DocumentNode>>(
      variant: variant,
      success: () => session.recentDocuments,
      empty: () => const <DocumentNode>[],
    );
  },
);

/// ---------------------------------------------------------------------------
/// Árbol de carpetas de documentos
/// ---------------------------------------------------------------------------

/// ---------------------------------------------------------------------------
/// Listado principal de documentos
/// ---------------------------------------------------------------------------
final documentListingProvider =
    FutureProvider.family<List<DocumentNode>, UiStateVariant>(
  (ref, variant) {
    final session = ref.watch(appSessionProvider);

    return resolveMockState<List<DocumentNode>>(
      variant: variant,
      success: () => session.documentListing,
      empty: () => const <DocumentNode>[],
    );
  },
);

/// ======================================================================
/// 📄 Listado de documentos desde Firestore (raíz)
/// ======================================================================
final firestoreDocumentListingProvider =
    StreamProvider<List<DocumentNode>>((ref) {
  final firestore = ref.read(firebaseFirestoreProvider);

  return firestore
      .collection('documents')
      .where('isDeleted', isEqualTo: false)
      .where('parentId', isEqualTo: '')
     // .orderBy('updatedAt', descending: true)  -------------------------------------------------->VER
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
/// Helper para formatear Timestamp de Firestore a string legible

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


// ======================================================================
// 🕒 Documentos recientes (últimos modificados) desde Firestore
// ======================================================================
// ======================================================================
// 🕒 Documentos recientes (últimos modificados) desde Firestore
// ======================================================================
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
              updatedByName =
                  userSnap.data()?['fullName'] as String? ?? '';
            }
          }

          // ✅ FORMATEO FECHA + HORA
          final formattedDate = _formatTimestamp(data['updatedAt']);

          // ✅ TEXTO FINAL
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

              // ✅ label visible
              updatedAt: updatedLabel,

              // ✅ para orden
              updatedAtRaw: data['updatedAt'],

              // ✅ 🔒 🔒 🔒 ESTO ES LO QUE FALTABA
              isLocked: data['isLocked'] ?? false,
              lockedAt:
                  (data['lockedAt'] as Timestamp?)?.toDate(),
              lockedByUserId: data['lockedByUserId'],
              lockedByFullName: data['lockedByFullName'],
            ),
          );
        }

        // ✅ ORDENAR
        results.sort((a, b) {
          final aTime = a.updatedAtRaw ?? Timestamp(0, 0);
          final bTime = b.updatedAtRaw ?? Timestamp(0, 0);
          return bTime.compareTo(aTime);
        });

        // ✅ LIMITAR
        return results.take(5).toList();
      });
});

// ======================================================================
// 🔍 Búsqueda textual de documentos en Firestore (REAL)
// ======================================================================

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

  /// ✅ cache simple para evitar múltiples queries al mismo usuario
  final Map<String, String> userCache = {};

  return Future.wait(
    snap.docs.where((doc) {
      final title =
          (doc.data()['title'] ?? '').toString().toLowerCase();
      return title.contains(normalizedQuery);
    }).map((doc) async {
      final data = doc.data();

      // ✅ ===============================
      // 🔹 usuario que actualizó
      // ✅ ===============================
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

      // ✅ ===============================
      // 🔹 fecha formateada
      // ✅ ===============================
      final timestamp = data['updatedAt'] as Timestamp?;
      final formattedDate = _formatTimestamp(timestamp);

      final updatedLabel = updatedByName.isNotEmpty
          ? 'Actualizado el $formattedDate - por $updatedByName'
          : 'Actualizado el $formattedDate';

      // ✅ ===============================
      // 🔒 SOLO DATOS RAW (SIN LÓGICA)
      // ✅ ===============================
      final lockedAt =
          (data['lockedAt'] as Timestamp?)?.toDate();

      // ✅ ===============================
      // 📦 MODEL UNIFICADO
      // ✅ ===============================
      final documentNode = DocumentNode(
        id: doc.id,
        name: data['title'] ?? 'Sin título',
        path: data['category'] != null
            ? 'En ${data['category']}'
            : 'Documentación',
        isFolder: false,

        updatedAt: updatedLabel,
        updatedAtRaw: data['updatedAt'] as Timestamp?,

        // 🔒 RAW (el modelo decide todo)
        isLocked: data['isLocked'] ?? false,
        lockedAt: lockedAt,
        lockedByUserId: data['lockedByUserId'],
        lockedByFullName: data['lockedByFullName'],
      );

      // ✅ ===============================
      // 🔎 RESULTADO FINAL
      // ✅ ===============================
      return SearchResultItem(
        doc: documentNode,
      );
    }),
  );
});
/// ======================================================================
/// 📄 Detalle REAL de documento desde Firestore
/// ======================================================================
final firestoreDocumentDetailProvider =
    FutureProvider.family<DocumentDetail, String>((ref, documentId) async {
  final firestore = ref.read(firebaseFirestoreProvider);

  final docSnap =
      await firestore.collection('documents').doc(documentId).get();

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
    FutureProvider.family<DocumentVersion,
        ({String documentId, String versionId})>((ref, args) async {
  final firestore = ref.read(firebaseFirestoreProvider);

  final documentSnap =
      await firestore.collection('documents').doc(args.documentId).get();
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
/////////////////////////////////////////////////////////
///Funcion que libera el bloqueo de un documento si el bloqueo ha expirado 
Future<void> releaseLockIfExpired({
  required FirebaseFirestore firestore,
  required DocumentNode doc,
}) async {
  if (!doc.isLockExpired) return;

  await firestore.collection('documents').doc(doc.id).update({
    'isLocked': false,
    'lockedByUserId': null,
    'lockedByFullName': null,
    'lockedAt': null,
  });
}

///////////////////////////////////////////////////////////////<<<<<<------------------------------------
/// Servicio para gestionar el bloqueo de documentos
///////////////////////////////////////////////////////////////<<<<<<------------------------------------
///////////////////////////////////////////////////////////////
/// Servicio para gestionar el bloqueo de documentos
///////////////////////////////////////////////////////////////

final lockServiceProvider = Provider<LockService>((ref) {
  final firestore = ref.read(firebaseFirestoreProvider);
  return LockService(firestore);
});

class LockService {
  LockService(this.firestore);
  final FirebaseFirestore firestore;

  // ✅ ✅ CAMBIO CLAVE: ahora usa DocumentDetail
 
Future<void> releaseLockIfExpired(dynamic doc) async {
  final bool isExpired =
      doc.isLockExpired; // funciona en ambos modelos

  if (!isExpired) return;

  await firestore.collection('documents').doc(doc.id).update({
    'isLocked': false,
    'lockedByUserId': null,
    'lockedByFullName': null,
    'lockedAt': null,
  });
}

}

// ✅ ✅ OPCIONAL (si querés mantener helper)
Future<void> checkExpiredLock(
  WidgetRef ref,
  DocumentDetail document,
) async {
  await ref
      .read(lockServiceProvider)
      .releaseLockIfExpired(document);
}

/*//////////////////////////////////////////////////////////////
// ======================================================================
// 🔍 Búsqueda de documentos (HÍBRIDO: MockData + Firestore snapshot)
// ======================================================================
final searchDocumentsProvider =
    FutureProvider.family<List<SearchResultItem>, String>(
  (ref, query) async {
    final firestore = ref.read(firebaseFirestoreProvider);

    // 🔌 Datasource híbrido
    final dataSource = SearchMockDataSource(firestore);

    // 🧠 Repository
    final repository = MockSearchRepository(dataSource);

    // 🔍 Búsqueda con snapshot obligatorio
    return repository.searchDocuments(query);
  },
);
*/
