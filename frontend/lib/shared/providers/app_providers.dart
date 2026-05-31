import 'dart:async';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monk_doc/core/utils/mock_async.dart';
import 'package:monk_doc/features/documents/services/document_service.dart';
import 'package:monk_doc/features/review/services/review_service.dart';
import 'package:monk_doc/shared/enums/ui_state_variant.dart';
import 'package:monk_doc/shared/mocks/mock_data.dart';
import 'package:monk_doc/shared/models/app_user.dart';
import 'package:monk_doc/shared/models/dashboard_item.dart';
import 'package:monk_doc/shared/models/document_detail.dart';
import 'package:monk_doc/shared/models/document_node.dart';
import 'package:monk_doc/shared/models/document_version.dart';
import 'package:monk_doc/shared/models/review_request.dart';
import 'package:monk_doc/shared/models/role_permission.dart';
import 'package:monk_doc/shared/models/settings_item.dart';
import 'package:monk_doc/shared/models/user_role.dart';
import 'firebase_providers.dart';

/// =====================================================
/// Helpers internos
/// =====================================================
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

/// =====================================================
/// Estado global de la sesión
/// =====================================================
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

/// =====================================================
/// Controlador de sesión y acciones globales
/// =====================================================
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

  // ---------------------------------------------------
  // Auth lifecycle
  // ---------------------------------------------------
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

  Future<void> logout() async {
    await _auth.signOut();
    state = AppSessionState.initial(isAuthenticated: false);
  }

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

  // ---------------------------------------------------
  // Perfil y roles
  // ---------------------------------------------------
  Future<void> updateProfile({
    required String fullName,
    required String email,
  }) async {
    state = state.copyWith(
      currentUser: state.currentUser.copyWith(fullName: fullName, email: email),
    );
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

  // ---------------------------------------------------
  // Permisos de documento
  // ---------------------------------------------------
  bool canEditNow(DocumentDetail doc) {
    final user = state.currentUser;
    final canEdit = user.role.canEditDocuments || user.id == doc.ownerId;
    final notLocked = !doc.isLockedValid || doc.lockedByUserId == user.id;

    return canEdit && notLocked;
  }

  bool canUnlockDocument(DocumentDetail doc) {
    final user = state.currentUser;
    final isOwner = doc.lockedByUserId == user.id;
    final isAdmin = user.role.isAdminRole;

    return doc.isLockedValid && (isOwner || isAdmin);
  }

  bool canSubmitReview(DocumentDetail doc) {
    final user = state.currentUser;
    return user.role.canEditDocuments || user.id == doc.ownerId;
  }

  bool isLockedByOther(DocumentDetail doc) {
    final user = state.currentUser;
    return doc.isLockedValid && doc.lockedByUserId != user.id;
  }

  // ---------------------------------------------------
  // Acciones de documento con validaciones
  // ---------------------------------------------------
  Future<void> tryEditDocument({
    required DocumentDetail document,
  }) async {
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

  // ---------------------------------------------------
  // Persistencia y operaciones de documento
  // ---------------------------------------------------
  Future<void> saveDocumentAndUnlock({
    required String documentId,
    required String markdown,
  }) async {
    final service = ref.read(documentServiceProvider);
    await service.saveDocumentAndUnlock(
      documentId: documentId,
      markdown: markdown,
    );
  }

  Future<void> saveDocument({
    required String documentId,
    required String markdown,
  }) async {
    final service = ref.read(documentServiceProvider);
    await service.saveDocument(
      documentId: documentId,
      markdown: markdown,
    );
  }

  Future<void> lockDocument({
    required String documentId,
  }) async {
    final service = ref.read(documentServiceProvider);
    await service.lockDocument(documentId);
  }

  Future<void> unlockDocument({
    required String documentId,
  }) async {
    final service = ref.read(documentServiceProvider);
    await service.unlockDocument(documentId);
  }

  Future<void> restoreDocumentVersion({
    required String documentId,
    required String versionId,
  }) async {
    final service = ref.read(documentServiceProvider);
    await service.restoreDocumentVersion(
      documentId: documentId,
      versionId: versionId,
    );
  }

  Future<void> deleteDocument(String documentId) async {
    final service = ref.read(documentServiceProvider);
    await service.deleteDocument(documentId);
  }

  // ---------------------------------------------------
  // Revisión de documentos
  // ---------------------------------------------------
  Future<void> sendDocumentToReview(String documentId) async {
    final service = ref.read(reviewServiceProvider);
    await service.sendDocumentToReview(documentId);
  }

  Future<void> approveReview(String reviewId) async {
    final service = ref.read(reviewServiceProvider);
    await service.approveReview(reviewId);
  }

  Future<void> rejectReview(String reviewId) async {
    final service = ref.read(reviewServiceProvider);
    await service.rejectReview(reviewId);
  }

  // ---------------------------------------------------
  // Organización de documentos y carpetas
  // ---------------------------------------------------
  Future<void> moveDocumentToFolder({
    required String documentId,
    required String folderId,
  }) async {
    final service = ref.read(documentServiceProvider);
    await service.moveDocumentToFolder(
      documentId: documentId,
      folderId: folderId,
    );
  }

  Future<void> createFolder({
    required String name,
    required String parentId,
  }) async {
    final user = _auth.currentUser;
    final service = ref.read(documentServiceProvider);

    await service.createFolder(
      name: name,
      parentId: parentId,
      createdByUid: user?.uid ?? '',
    );
  }

  Future<void> renameFolder({
    required String folderId,
    required String newName,
  }) async {
    final service = ref.read(documentServiceProvider);
    await service.renameFolder(
      folderId: folderId,
      newName: newName,
    );
  }

  Future<DocumentDetail> createDocument(
    String name, {
    String parentId = '',
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('Usuario no autenticado');
    }

    final service = ref.read(documentServiceProvider);
    final detail = await service.createDocument(
      name: name,
      parentId: parentId,
      userId: user.uid,
      userFullName: state.currentUser.fullName,
    );

    state = state.copyWith(
      documents: {
        ...state.documents,
        detail.id: detail,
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
    if (user == null) {
      throw Exception('Usuario no autenticado');
    }

    final service = ref.read(documentServiceProvider);
    final detail = await service.createDocumentFromMarkdownFile(
      name: name,
      markdownContent: markdownContent,
      parentId: parentId,
      userId: user.uid,
      userFullName: state.currentUser.fullName,
    );

    state = state.copyWith(
      documents: {
        ...state.documents,
        detail.id: detail,
      },
    );

    return detail;
  }
}

/// =====================================================
/// Providers para sesión, documentos y datos maestros
/// =====================================================
final appSessionProvider =
    NotifierProvider<AppSessionController, AppSessionState>(
  AppSessionController.new,
);

final profileProvider = FutureProvider.family<AppUser, UiStateVariant>(
  (ref, variant) {
    final session = ref.watch(appSessionProvider);
    return resolveMockState<AppUser>(
      variant: variant,
      success: () => session.currentUser,
      empty: () => session.currentUser,
    );
  },
);

final dashboardActionsProvider =
    FutureProvider.family<List<DashboardItem>, UiStateVariant>((ref, variant) {
  final session = ref.watch(appSessionProvider);
  return resolveMockState<List<DashboardItem>>(
    variant: variant,
    success: () => session.dashboardActions,
    empty: () => const <DashboardItem>[],
  );
});

final settingsItemsProvider =
    FutureProvider.family<List<SettingsItem>, UiStateVariant>((ref, variant) {
  final session = ref.watch(appSessionProvider);
  return resolveMockState(
    variant: variant,
    success: () => session.settings,
    empty: () => const [],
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

/// =====================================================
/// Providers de documento de sesión
/// =====================================================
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

final documentListingProvider =
    FutureProvider.family<List<DocumentNode>, UiStateVariant>((ref, variant) {
  final session = ref.watch(appSessionProvider);
  return resolveMockState<List<DocumentNode>>(
    variant: variant,
    success: () => session.documentListing,
    empty: () => const <DocumentNode>[],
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
