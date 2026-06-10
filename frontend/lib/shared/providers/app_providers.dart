import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monk_doc/shared/domain/document_access_policy.dart';
import 'package:monk_doc/core/utils/mock_async.dart';
import 'package:monk_doc/shared/enums/ui_state_variant.dart';
import 'package:monk_doc/features/auth/data/services/session_auth_service.dart';
import 'package:monk_doc/features/auth/data/services/user_admin_service.dart';
import 'package:monk_doc/shared/models/app_user.dart';
import 'package:monk_doc/shared/models/dashboard_item.dart';
import 'package:monk_doc/shared/models/document_detail.dart';
import 'package:monk_doc/shared/models/document_node.dart';
import 'package:monk_doc/shared/models/document_version.dart';
import 'package:monk_doc/shared/models/review_request.dart';
import 'package:monk_doc/shared/models/role_permission.dart';
import 'package:monk_doc/shared/models/settings_item.dart';
import 'package:monk_doc/shared/models/user_role.dart';
import 'package:monk_doc/features/documents/data/services/documents_mutation_service.dart';
import 'package:monk_doc/features/review/data/services/review_mutation_service.dart';
import 'package:monk_doc/shared/providers/firebase_client_providers.dart';
import 'package:monk_doc/shared/providers/firestore_provider.dart';

export 'firebase_client_providers.dart';
export 'firestore_provider.dart';

String _buildInitials(String fullName) {
  final parts = fullName.trim().split(' ');
  if (parts.isEmpty || parts.first.isEmpty) return '';
  if (parts.length == 1) {
    return parts.first[0].toUpperCase();
  }
  return (parts[0][0] + parts[1][0]).toUpperCase();
}

// estado global de la sesión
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
      currentUser: const AppUser(
        id: '',
        email: '',
        fullName: '',
        initials: '',
        role: '',
        memberSince: '',
      ),
      dashboardActions: const <DashboardItem>[
        DashboardItem(
          id: 'docs',
          title: 'Mis documentos',
          description: 'Accedé a toda tu documentación.',
          iconKey: 'document',
        ),
      ],
      documentTree: const [],
      documentListing: const [],
      recentDocuments: const [],
      documents: const {},
      documentVersions: const {},
      pendingReviews: const [],
      submittedReviews: const [],
      completedReviews: const [],
      roles: const [],
      settings: const [],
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

// controlador de la sesión delega operaciones a los servicios que ejecutan Cloud Functions
class AppSessionController extends Notifier<AppSessionState> {
  FirebaseAuth get _auth => ref.read(firebaseAuthProvider);
  DocumentAccessPolicy get _documentAccessPolicy =>
      const DocumentAccessPolicy();

  StreamSubscription<User?>? _authSub;

  @override
  AppSessionState build() {
    _authSub = _auth.authStateChanges().listen(_onAuthChanged);
    ref.listen<AsyncValue<AppUser?>>(
      firestoreCurrentUserProvider,
      (previous, next) {
        final profile = next.valueOrNull;
        if (profile == null) {
          return;
        }

        state = state.copyWith(currentUser: profile);
      },
    );

    ref.onDispose(() {
      _authSub?.cancel();
    });

    return AppSessionState.initial(isAuthenticated: false);
  }

  // carga el perfil del usuario o lo crea si no existe
  Future<void> _bootstrapOrLoadProfile(String uid) async {
    final authService = ref.read(sessionAuthServiceProvider);
    var profile = await authService.loadUserProfile(uid);

    if (profile == null) {
      await authService.bootstrapUserSession();
      profile = await authService.loadUserProfile(uid);
    }

    if (profile != null) {
      state = state.copyWith(
        isAuthenticated: true,
        currentUser: profile,
      );
    }
  }

  // puede editar el documento ahora (shared - domain - policy)
  bool canEditNow(DocumentDetail doc) {
    return _documentAccessPolicy.canEditNow(doc, state.currentUser);
  }

  // puede desbloquear el documento ahora (shared - domain - policy)
  bool canUnlockDocument(DocumentDetail doc) {
    return _documentAccessPolicy.canUnlockDocument(doc, state.currentUser);
  }

  // puede enviar el documento a revisión (shared - domain - policy)
  bool canSubmitReview(DocumentDetail doc) {
    return _documentAccessPolicy.canSubmitReview(doc, state.currentUser);
  }

  // está bloqueado por otro usuario (shared - domain - policy)
  bool isLockedByOther(DocumentDetail doc) {
    return _documentAccessPolicy.isLockedByOther(doc, state.currentUser);
  }

  // intenta editar el documento (features - documents - services - documents_mutation_service.dart)
  Future<void> tryEditDocument({required DocumentDetail document}) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Usuario no autenticado');
    }

    await ref
        .read(documentsMutationServiceProvider)
        .lockDocument(documentId: document.id);
  }

  // intenta desbloquear el documento 
  Future<void> tryUnlockDocument(DocumentDetail document) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Usuario no autenticado');
    }

    if (!canUnlockDocument(document)) {
      throw Exception('No tenés permisos para desbloquear.');
    }

    await ref
        .read(documentsMutationServiceProvider)
        .unlockDocument(documentId: document.id);
  }

  // intenta eliminar el documento 
  Future<void> tryDeleteDocument(String documentId) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Usuario no autenticado');
    }

    await ref.read(documentsMutationServiceProvider).deleteDocument(documentId);
  }

  // intenta enviar el documento a revisión
  Future<void> trySendDocumentToReview(DocumentDetail document) async {
    await ref
        .read(reviewMutationServiceProvider)
        .sendDocumentToReview(document.id);
  }

  // actualiza el estado de la sesión cuando el usuario cambia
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

    _syncUserProfile(user.uid);
  }

  Future<void> _syncUserProfile(String uid) async {
    await _bootstrapOrLoadProfile(uid);
  }

  // guarda el documento y desbloquea
  Future<void> saveDocumentAndUnlock({
    required String documentId,
    required String markdown,
    String? category,
    String? parentId,
  }) async {
    await ref
        .read(documentsMutationServiceProvider)
        .saveDocumentAndUnlock(
          documentId: documentId,
          markdown: markdown,
          category: category,
          parentId: parentId,
        );
  }

  // desbloquea el documento
  Future<void> unlockDocument({required String documentId}) async {
    await ref
        .read(documentsMutationServiceProvider)
        .unlockDocument(documentId: documentId);
  }

  // mueve el documento a una carpeta
  Future<void> moveDocumentToFolder({
    required String documentId,
    required String folderId,
    required String category,
  }) async {
    await ref
        .read(documentsMutationServiceProvider)
        .moveDocumentToFolder(
          documentId: documentId,
          folderId: folderId,
          category: category,
        );
  }

  // crea una carpeta
  Future<void> createFolder({
    required String name,
    required String parentId,
    String folderScope = 'personal',
  }) async {
    await ref
        .read(documentsMutationServiceProvider)
        .createFolder(
          name: name,
          parentId: parentId,
          folderScope: folderScope,
        );
  }

  // elimina una carpeta
  Future<void> deleteFolder({required String folderId}) async {
    await ref
        .read(documentsMutationServiceProvider)
        .deleteFolder(folderId: folderId);
  }

  // renombra una carpeta
  Future<void> renameFolder({
    required String folderId,
    required String newName,
  }) async {
    await ref
        .read(documentsMutationServiceProvider)
        .renameFolder(folderId: folderId, newName: newName);
  }

  // actualiza el perfil del usuario
  Future<void> updateProfile({
    required String fullName,
  }) async {
    final updatedProfile = await ref
        .read(sessionAuthServiceProvider)
        .updateProfileName(fullName: fullName);

    if (updatedProfile != null) {
      state = state.copyWith(currentUser: updatedProfile);
    }
  }

  // inicia la sesión
  Future<void> bootstrapSession() async {
    final user = _auth.currentUser;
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

    await _bootstrapOrLoadProfile(user.uid);
  }

  // inicia sesión con email y contraseña
  Future<void> signInWithPassword({
    required String email,
    required String password,
  }) async {
    await ref
        .read(sessionAuthServiceProvider)
        .signInWithPassword(email: email, password: password);
  }

  // crea un documento
  Future<DocumentDetail> createDocument(
    String name, {
    String parentId = '',
    String category = 'Documentación',
  }) async {
    if (_auth.currentUser == null) {
      throw Exception('Usuario no autenticado');
    }

    final detail = await ref
        .read(documentsMutationServiceProvider)
        .createDocument(
          name: name,
          parentId: parentId,
          category: category,
        );

    state = state.copyWith(documents: {...state.documents, detail.id: detail});
    return detail;
  }

  // crea un documento desde un archivo markdown
  Future<DocumentDetail> createDocumentFromMarkdownFile({
    required String name,
    required String markdownContent,
    String parentId = '',
    String category = 'Guías',
  }) async {
    if (_auth.currentUser == null) throw Exception('Usuario no autenticado');

    final detail = await ref
        .read(documentsMutationServiceProvider)
        .createDocumentFromMarkdownFile(
          name: name,
          markdownContent: markdownContent,
          parentId: parentId,
          category: category,
        );

    state = state.copyWith(documents: {...state.documents, detail.id: detail});
    return detail;
  }
  
  // guarda el documento
  Future<void> saveDocument({
    required String documentId,
    required String markdown,
  }) async {
    await ref
        .read(documentsMutationServiceProvider)
        .saveDocument(documentId: documentId, markdown: markdown);
  }

  // restaura una versión del documento
  Future<void> restoreDocumentVersion({
    required String documentId,
    required String versionId,
  }) async {
    await ref
        .read(documentsMutationServiceProvider)
        .restoreDocumentVersion(documentId: documentId, versionId: versionId);
  }

  // bloquea el documento
  Future<void> lockDocument({required String documentId}) async {
    await ref
        .read(documentsMutationServiceProvider)
        .lockDocument(documentId: documentId);
  }

  // elimina el documento
  Future<void> deleteDocument(String documentId) async {
    await ref.read(documentsMutationServiceProvider).deleteDocument(documentId);
  }

  // aprueba una revisión
  Future<void> approveReview(String reviewId) async {
    await ref.read(reviewMutationServiceProvider).approveReview(reviewId);
  }

  // rechaza una revisión
  Future<void> rejectReview(String reviewId) async {
    await ref.read(reviewMutationServiceProvider).rejectReview(reviewId);
  }

  // cierra la sesión
  Future<void> logout() async {
    await ref.read(sessionAuthServiceProvider).logout();
    state = AppSessionState.initial(isAuthenticated: false);
  }

  // envía el documento a revisión
  Future<void> sendDocumentToReview(String documentId) async {
    await ref
        .read(reviewMutationServiceProvider)
        .sendDocumentToReview(documentId);
  }

  bool get isCurrentUserAdmin => state.currentUser.role.isAdminRole;

  // asigna un rol al usuario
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

    await ref
        .read(userAdminServiceProvider)
        .assignUserRole(userId: userId, role: role);

    if (state.currentUser.id == userId) {
      state = state.copyWith(
        currentUser: state.currentUser.copyWith(role: role.value),
      );
    }
  }
}

// proveedor de la sesión de la aplicación
final appSessionProvider =
    NotifierProvider<AppSessionController, AppSessionState>(
      AppSessionController.new,
    );

final settingsItemsProvider =
    FutureProvider.family<List<SettingsItem>, UiStateVariant>((ref, variant) {
      final session = ref.watch(appSessionProvider);
      return resolveMockState(
        variant: variant,
        success: () => session.settings,
        empty: () => const [],
      );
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

