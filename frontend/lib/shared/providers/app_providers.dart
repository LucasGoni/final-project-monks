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

final firebaseAuthProvider = Provider<FirebaseAuth>((ref) {
  return FirebaseAuth.instance;
});

final firebaseFirestoreProvider = Provider<FirebaseFirestore>((ref) {
  return FirebaseFirestore.instance;
});

/// Modela el estado mutable del MVP respaldado por Firebase.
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

  /// Construye el estado inicial del frontend a partir de los mocks.
  factory AppSessionState.initial({bool isAuthenticated = false}) {
    return AppSessionState(
      isAuthenticated: isAuthenticated,
      currentUser: MockData.currentUser,
      dashboardActions: MockData.dashboardActions,
      documentTree: MockData.documentTree,
      documentListing: MockData.documentListing,
      recentDocuments: MockData.recentDocuments,
      documents: <String, DocumentDetail>{
        MockData.documentDetail.id: MockData.documentDetail.copyWith(
          status: 'Publicado',
          categoryLabel: 'Guias',
          ownerId: MockData.currentUser.id,
          ownerName: MockData.currentUser.fullName,
        ),
        for (final item in MockData.documentListing.where(
          (item) => !item.isFolder && item.id != MockData.documentDetail.id,
        ))
          item.id: DocumentDetail(
            id: item.id,
            title: item.name,
            breadcrumb: item.path.replaceAll(' / ', ' › '),
            versionLabel: 'Versión 1 (actual)',
            updatedByLabel: item.updatedLabel,
            status: 'Publicado',
            categoryLabel: AppSessionController._categoryFromPath(item.path),
            ownerId: MockData.currentUser.id,
            ownerName: MockData.currentUser.fullName,
            markdownContent:
                '# ${item.name}\n\nDocumento generado en modo mock para el MVP.',
          ),
      },
      documentVersions: <String, List<DocumentVersion>>{
        MockData.documentDetail.id: MockData.versions,
        for (final item in MockData.documentListing.where(
          (item) => !item.isFolder,
        ))
          item.id: const <DocumentVersion>[
            DocumentVersion(
              id: 'v1',
              versionLabel: 'Versión 1',
              author: 'Juan Pérez',
              createdAtLabel: 'hoy',
              isCurrent: true,
            ),
          ],
      },
      pendingReviews: MockData.pendingReviewRequests,
      submittedReviews: MockData.submittedReviewRequests,
      completedReviews: MockData.completedReviewRequests,
      roles: MockData.roles,
      settings: MockData.settings,
    );
  }

  /// Crea una copia parcial del estado global del frontend.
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

/// Controla auth y persistencia de workspace sobre Firebase.
class AppSessionController extends Notifier<AppSessionState> {
  FirebaseAuth get _auth => ref.read(firebaseAuthProvider);

  FirebaseFirestore get _firestore => ref.read(firebaseFirestoreProvider);

  @override
  AppSessionState build() {
    return AppSessionState.initial(isAuthenticated: _auth.currentUser != null);
  }

  /// Carga sesión, perfil y workspace desde Firebase al iniciar.
  Future<void> bootstrapSession() async {
    final user = _auth.currentUser;
    if (user == null) {
      state = AppSessionState.initial(isAuthenticated: false);
      return;
    }

    try {
      final profile = await _ensureUserProfile(
        user: user,
      ).timeout(const Duration(seconds: 8));
      final workspace = await _loadWorkspace(
        uid: user.uid,
        profile: profile,
      ).timeout(const Duration(seconds: 8));
      state = workspace;
    } catch (_) {
      await _auth.signOut();
      state = AppSessionState.initial(isAuthenticated: false);
    }
  }

  /// Inicia sesión con email y contraseña usando Firebase Auth.
  Future<String?> loginWithEmail({
    required String email,
    required String password,
  }) async {
    final validationError = _validateLoginInput(
      email: email,
      password: password,
    );
    if (validationError != null) {
      return validationError;
    }

    try {
      await _auth.signInWithEmailAndPassword(email: email, password: password);
      await bootstrapSession();
      if (!state.isAuthenticated) {
        return 'La sesión se abrió, pero no pudimos cargar tu espacio de trabajo. Verificá Firestore.';
      }
      return null;
    } on FirebaseAuthException catch (error) {
      return _mapAuthError(error);
    } on FirebaseException catch (error) {
      return _mapFirebaseError(error);
    } catch (_) {
      return 'Ocurrió un error inesperado al iniciar sesión.';
    }
  }

  /// Inicia sesión con Google usando el flujo oficial de Firebase Auth para web.
  Future<String?> loginWithGoogle() async {
    try {
      final provider = GoogleAuthProvider()
        ..addScope('email')
        ..setCustomParameters(<String, String>{'prompt': 'select_account'});
      await _auth.signInWithPopup(provider);
      await bootstrapSession();
      if (!state.isAuthenticated) {
        return 'La sesión de Google se abrió, pero no pudimos cargar tu espacio de trabajo. Verificá Firestore.';
      }
      return null;
    } on FirebaseAuthException catch (error) {
      return _mapAuthError(error);
    } on FirebaseException catch (error) {
      return _mapFirebaseError(error);
    } catch (_) {
      return 'Ocurrió un error inesperado al iniciar con Google.';
    }
  }

  /// Registra un usuario con email y contraseña usando Firebase Auth.
  Future<String?> registerWithEmail({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final validationError = _validateRegisterInput(
      fullName: fullName,
      email: email,
      password: password,
    );
    if (validationError != null) {
      return validationError;
    }

    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      await credential.user?.updateDisplayName(fullName);
      await credential.user?.sendEmailVerification();
      await _ensureUserProfile(
        user: credential.user!,
        fullNameOverride: fullName,
      );
      await _seedWorkspaceIfNeeded(credential.user!.uid);
      await _auth.signOut();
      state = AppSessionState.initial(isAuthenticated: false);
      return null;
    } on FirebaseAuthException catch (error) {
      return _mapAuthError(error);
    } on FirebaseException catch (error) {
      await _auth.signOut();
      state = AppSessionState.initial(isAuthenticated: false);
      return _mapFirebaseError(error);
    } catch (_) {
      await _auth.signOut();
      state = AppSessionState.initial(isAuthenticated: false);
      return 'Ocurrió un error inesperado al crear la cuenta.';
    }
  }

  /// Envía el email de recuperación mediante Firebase Auth.
  Future<String?> sendPasswordReset(String email) async {
    if (email.trim().isEmpty) {
      return 'Ingresá tu correo electrónico.';
    }

    try {
      await _auth.sendPasswordResetEmail(email: email);
      return null;
    } on FirebaseAuthException catch (error) {
      return _mapAuthError(error);
    } on FirebaseException catch (error) {
      return _mapFirebaseError(error);
    } catch (_) {
      return 'No pudimos enviar el email de recuperación.';
    }
  }

  /// Cierra sesión con Firebase Auth y limpia el estado local.
  Future<void> logout() async {
    await _auth.signOut();
    state = AppSessionState.initial(isAuthenticated: false);
  }

  /// Actualiza el perfil y lo persiste en Firestore.
  Future<void> updateProfile({
    required String fullName,
    required String email,
  }) async {
    final updatedUser = state.currentUser.copyWith(
      fullName: fullName,
      email: email,
      initials: _buildInitials(fullName),
    );

    state = state.copyWith(currentUser: updatedUser);
    await _persistUserProfile(updatedUser);
    await _persistWorkspace();
  }

  /// Agrega una carpeta nueva al explorador y la persiste.
  Future<void> createFolder(String name) async {
    final folder = DocumentNode(
      id: 'folder-${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      path: 'Documentación / $name',
      updatedLabel: 'Actualizado recién',
      isFolder: true,
    );

    final root = state.documentTree.first;
    final updatedRoot = root.copyWith(
      children: <DocumentNode>[folder, ...root.children],
    );

    state = state.copyWith(
      documentTree: <DocumentNode>[updatedRoot],
      documentListing: <DocumentNode>[folder, ...state.documentListing],
    );
    await _persistWorkspace();
  }

  /// Crea un documento nuevo y lo persiste en Firestore.
  Future<DocumentDetail> createDocument(String name) async {
    final normalizedName = name.trim().endsWith('.md')
        ? name.trim()
        : '${name.trim()}.md';
    final id = 'doc-${DateTime.now().millisecondsSinceEpoch}';
    final detail = DocumentDetail(
      status: 'Borrador',
      categoryLabel: 'Guias',
      ownerId: state.currentUser.id,
      ownerName: state.currentUser.fullName,
      id: id,
      title: normalizedName,
      breadcrumb: 'Documentación › Guías',
      versionLabel: 'Versión 1 (actual)',
      updatedByLabel: 'Creado recién por ${state.currentUser.fullName}',
      markdownContent: '# $normalizedName\n\nEmpezá a escribir acá.',
    );
    final node = DocumentNode(
      id: id,
      name: normalizedName,
      path: 'Documentación / Guías',
      updatedLabel: 'Actualizado recién',
      isFolder: false,
    );

    state = state.copyWith(
      documents: <String, DocumentDetail>{...state.documents, id: detail},
      documentListing: <DocumentNode>[node, ...state.documentListing],
      recentDocuments: <DocumentNode>[node, ...state.recentDocuments],
      documentVersions: <String, List<DocumentVersion>>{
        ...state.documentVersions,
        id: <DocumentVersion>[
          DocumentVersion(
            id: 'v1',
            versionLabel: 'Versión 1',
            author: state.currentUser.fullName,
            createdAtLabel: 'recién',
            isCurrent: true,
          ),
        ],
      },
    );

    await _persistWorkspace();
    return detail;
  }

  /// Guarda el contenido actual de un documento y genera nueva versión.
  Future<void> saveDocument({
    required String documentId,
    required String markdown,
  }) async {
    final current = state.documents[documentId];
    if (current == null) return;

    final existingVersions =
        state.documentVersions[documentId] ?? const <DocumentVersion>[];
    final nextVersionNumber = existingVersions.length + 1;
    final currentVersions = existingVersions
        .map((item) => item.copyWith(isCurrent: false))
        .toList();
    final newVersion = DocumentVersion(
      id: 'v$nextVersionNumber',
      versionLabel: 'Versión $nextVersionNumber',
      author: state.currentUser.fullName,
      createdAtLabel: 'recién',
      isCurrent: true,
    );
    final updatedDetail = current.copyWith(
      markdownContent: markdown,
      versionLabel: 'Versión $nextVersionNumber (actual)',
      updatedByLabel: 'Actualizado recién por ${state.currentUser.fullName}',
    );

    state = state.copyWith(
      documents: <String, DocumentDetail>{
        ...state.documents,
        documentId: updatedDetail,
      },
      documentVersions: <String, List<DocumentVersion>>{
        ...state.documentVersions,
        documentId: <DocumentVersion>[newVersion, ...currentVersions],
      },
      recentDocuments: _upsertRecentDocument(
        documentId: documentId,
        title: updatedDetail.title,
        updatedLabel: 'Actualizado recién',
      ),
      documentListing: _upsertListingDocument(
        documentId: documentId,
        title: updatedDetail.title,
        updatedLabel: 'Actualizado recién',
      ),
    );
    await _persistWorkspace();
  }

  /// Envía un documento a revisión y crea la solicitud persistida.
  Future<void> sendDocumentToReview(String documentId) async {
    final detail = state.documents[documentId];
    if (detail == null) return;

    final request = ReviewRequest(
      id: 'review-${DateTime.now().millisecondsSinceEpoch}',
      documentName: detail.title,
      requestedBy: state.currentUser.fullName,
      timeLabel: 'Hace instantes',
      status: 'Pendiente',
    );

    state = state.copyWith(
      pendingReviews: <ReviewRequest>[request, ...state.pendingReviews],
    );
    await _persistWorkspace();
  }

  /// Aprueba una revisión y la mueve a completadas.
  Future<void> approveReview(String reviewId) async {
    final review = getReviewById(reviewId);
    if (review == null) return;

    state = state.copyWith(
      pendingReviews: state.pendingReviews
          .where((item) => item.id != reviewId)
          .toList(),
      completedReviews: <ReviewRequest>[
        review.copyWith(status: 'Aprobada', timeLabel: 'Hace instantes'),
        ...state.completedReviews,
      ],
    );
    await _persistWorkspace();
  }

  /// Rechaza una revisión y la mueve a completadas.
  Future<void> rejectReview(String reviewId) async {
    final review = getReviewById(reviewId);
    if (review == null) return;

    state = state.copyWith(
      pendingReviews: state.pendingReviews
          .where((item) => item.id != reviewId)
          .toList(),
      completedReviews: <ReviewRequest>[
        review.copyWith(status: 'Rechazada', timeLabel: 'Hace instantes'),
        ...state.completedReviews,
      ],
    );
    await _persistWorkspace();
  }

  /// Busca una revisión en cualquier columna del estado.
  ReviewRequest? getReviewById(String reviewId) {
    for (final item in <ReviewRequest>[
      ...state.pendingReviews,
      ...state.submittedReviews,
      ...state.completedReviews,
    ]) {
      if (item.id == reviewId) {
        return item;
      }
    }
    return null;
  }

  Future<AppUser> _ensureUserProfile({
    required User user,
    String? fullNameOverride,
  }) async {
    final userRef = _firestore.collection('users').doc(user.uid);
    final snapshot = await userRef.get();

    if (!snapshot.exists) {
      final fullName =
          fullNameOverride ??
          user.displayName ??
          user.email?.split('@').first ??
          'Usuario MonkDoc';
      final profile = AppUser(
        id: user.uid,
        fullName: fullName,
        email: user.email ?? '',
        role: 'Administrador',
        initials: _buildInitials(fullName),
        memberSince: 'Abril 2026',
      );
      await userRef.set(_userToMap(profile));
      return profile;
    }

    return _userFromMap(
      user.uid,
      snapshot.data() ?? <String, dynamic>{},
      fallbackEmail: user.email ?? '',
    );
  }

  Future<void> _persistUserProfile(AppUser user) async {
    final firebaseUser = _auth.currentUser;
    if (firebaseUser == null) return;
    await _firestore
        .collection('users')
        .doc(firebaseUser.uid)
        .set(_userToMap(user), SetOptions(merge: true));
  }

  Future<AppSessionState> _loadWorkspace({
    required String uid,
    required AppUser profile,
  }) async {
    final workspaceRef = _firestore.collection('workspaces').doc(uid);
    final snapshot = await workspaceRef.get();

    if (!snapshot.exists) {
      await _seedWorkspaceIfNeeded(uid);
      return AppSessionState.initial(
        isAuthenticated: true,
      ).copyWith(currentUser: profile);
    }

    final data = snapshot.data() ?? <String, dynamic>{};
    return AppSessionState(
      isAuthenticated: true,
      currentUser: profile,
      dashboardActions: MockData.dashboardActions,
      documentTree: _listFromDynamic(
        data['documentTree'],
        (map) => _documentNodeFromMap(map),
      ),
      documentListing: _listFromDynamic(
        data['documentListing'],
        (map) => _documentNodeFromMap(map),
      ),
      recentDocuments: _listFromDynamic(
        data['recentDocuments'],
        (map) => _documentNodeFromMap(map),
      ),
      documents: _documentsMapFromDynamic(data['documents']),
      documentVersions: _documentVersionsMapFromDynamic(
        data['documentVersions'],
      ),
      pendingReviews: _listFromDynamic(
        data['pendingReviews'],
        (map) => _reviewRequestFromMap(map),
      ),
      submittedReviews: _listFromDynamic(
        data['submittedReviews'],
        (map) => _reviewRequestFromMap(map),
      ),
      completedReviews: _listFromDynamic(
        data['completedReviews'],
        (map) => _reviewRequestFromMap(map),
      ),
      roles: _listFromDynamic(data['roles'], (map) => _roleFromMap(map)),
      settings: MockData.settings,
    );
  }

  Future<void> _seedWorkspaceIfNeeded(String uid) async {
    final seed = AppSessionState.initial(isAuthenticated: true);
    await _firestore
        .collection('workspaces')
        .doc(uid)
        .set(_workspaceToMap(seed));
  }

  Future<void> _persistWorkspace() async {
    final user = _auth.currentUser;
    if (user == null) return;

    await _firestore
        .collection('workspaces')
        .doc(user.uid)
        .set(_workspaceToMap(state), SetOptions(merge: true));
  }

  Map<String, dynamic> _workspaceToMap(AppSessionState value) {
    return <String, dynamic>{
      'documentTree': value.documentTree.map(_documentNodeToMap).toList(),
      'documentListing': value.documentListing.map(_documentNodeToMap).toList(),
      'recentDocuments': value.recentDocuments.map(_documentNodeToMap).toList(),
      'documents': value.documents.map(
        (key, item) =>
            MapEntry<String, dynamic>(key, _documentDetailToMap(item)),
      ),
      'documentVersions': value.documentVersions.map(
        (key, versions) => MapEntry<String, dynamic>(
          key,
          versions.map(_documentVersionToMap).toList(),
        ),
      ),
      'pendingReviews': value.pendingReviews.map(_reviewRequestToMap).toList(),
      'submittedReviews': value.submittedReviews
          .map(_reviewRequestToMap)
          .toList(),
      'completedReviews': value.completedReviews
          .map(_reviewRequestToMap)
          .toList(),
      'roles': value.roles.map(_roleToMap).toList(),
    };
  }

  List<T> _listFromDynamic<T>(
    dynamic raw,
    T Function(Map<String, dynamic>) parser,
  ) {
    final items = raw is List ? raw : const <dynamic>[];
    return items
        .whereType<Map>()
        .map((item) => parser(Map<String, dynamic>.from(item)))
        .toList();
  }

  Map<String, DocumentDetail> _documentsMapFromDynamic(dynamic raw) {
    if (raw is! Map) {
      return AppSessionState.initial().documents;
    }

    return raw.map<String, DocumentDetail>((key, value) {
      return MapEntry<String, DocumentDetail>(
        key.toString(),
        _documentDetailFromMap(
          key.toString(),
          Map<String, dynamic>.from(value as Map),
        ),
      );
    });
  }

  Map<String, List<DocumentVersion>> _documentVersionsMapFromDynamic(
    dynamic raw,
  ) {
    if (raw is! Map) {
      return AppSessionState.initial().documentVersions;
    }

    return raw.map<String, List<DocumentVersion>>((key, value) {
      final versions = value is List ? value : const <dynamic>[];
      return MapEntry<String, List<DocumentVersion>>(
        key.toString(),
        versions
            .whereType<Map>()
            .map(
              (item) =>
                  _documentVersionFromMap(Map<String, dynamic>.from(item)),
            )
            .toList(),
      );
    });
  }

  Map<String, dynamic> _userToMap(AppUser user) {
    return <String, dynamic>{
      'fullName': user.fullName,
      'email': user.email,
      'role': user.role,
      'initials': user.initials,
      'memberSince': user.memberSince,
    };
  }

  AppUser _userFromMap(
    String id,
    Map<String, dynamic> map, {
    required String fallbackEmail,
  }) {
    return AppUser(
      id: id,
      fullName: map['fullName'] as String? ?? 'Usuario MonkDoc',
      email: map['email'] as String? ?? fallbackEmail,
      role: map['role'] as String? ?? 'Administrador',
      initials: map['initials'] as String? ?? 'UM',
      memberSince: map['memberSince'] as String? ?? 'Abril 2026',
    );
  }

  Map<String, dynamic> _documentNodeToMap(DocumentNode node) {
    return <String, dynamic>{
      'id': node.id,
      'name': node.name,
      'path': node.path,
      'updatedLabel': node.updatedLabel,
      'isFolder': node.isFolder,
      'children': node.children.map(_documentNodeToMap).toList(),
    };
  }

  DocumentNode _documentNodeFromMap(Map<String, dynamic> map) {
    return DocumentNode(
      id: map['id'] as String? ?? '',
      name: map['name'] as String? ?? '',
      path: map['path'] as String? ?? '',
      updatedLabel: map['updatedLabel'] as String? ?? '',
      isFolder: map['isFolder'] as bool? ?? false,
      children: _listFromDynamic(
        map['children'],
        (item) => _documentNodeFromMap(item),
      ),
    );
  }

  Map<String, dynamic> _documentDetailToMap(DocumentDetail detail) {
    return <String, dynamic>{
      'id': detail.id,
      'title': detail.title,
      'breadcrumb': detail.breadcrumb,
      'versionLabel': detail.versionLabel,
      'updatedByLabel': detail.updatedByLabel,
      'status': detail.status,
      'categoryLabel': detail.categoryLabel,
      'ownerId': detail.ownerId,
      'ownerName': detail.ownerName,
      'markdownContent': detail.markdownContent,
    };
  }

  DocumentDetail _documentDetailFromMap(String id, Map<String, dynamic> map) {
    return DocumentDetail(
      id: id,
      title: map['title'] as String? ?? '',
      breadcrumb: map['breadcrumb'] as String? ?? '',
      versionLabel: map['versionLabel'] as String? ?? '',
      updatedByLabel: map['updatedByLabel'] as String? ?? '',
      status: map['status'] as String? ?? 'Borrador',
      categoryLabel:
          map['categoryLabel'] as String? ??
          _categoryFromBreadcrumb(map['breadcrumb'] as String? ?? ''),
      ownerId: map['ownerId'] as String? ?? '',
      ownerName: map['ownerName'] as String? ?? 'Sin owner',
      markdownContent: map['markdownContent'] as String? ?? '',
    );
  }

  Map<String, dynamic> _documentVersionToMap(DocumentVersion version) {
    return <String, dynamic>{
      'id': version.id,
      'versionLabel': version.versionLabel,
      'author': version.author,
      'createdAtLabel': version.createdAtLabel,
      'isCurrent': version.isCurrent,
    };
  }

  DocumentVersion _documentVersionFromMap(Map<String, dynamic> map) {
    return DocumentVersion(
      id: map['id'] as String? ?? '',
      versionLabel: map['versionLabel'] as String? ?? '',
      author: map['author'] as String? ?? '',
      createdAtLabel: map['createdAtLabel'] as String? ?? '',
      isCurrent: map['isCurrent'] as bool? ?? false,
    );
  }

  Map<String, dynamic> _reviewRequestToMap(ReviewRequest review) {
    return <String, dynamic>{
      'id': review.id,
      'documentName': review.documentName,
      'requestedBy': review.requestedBy,
      'timeLabel': review.timeLabel,
      'status': review.status,
      'comments': review.comments
          .map(
            (comment) => <String, dynamic>{
              'id': comment.id,
              'author': comment.author,
              'message': comment.message,
              'initials': comment.initials,
            },
          )
          .toList(),
    };
  }

  ReviewRequest _reviewRequestFromMap(Map<String, dynamic> map) {
    final comments =
        (map['comments'] is List ? map['comments'] as List : const <dynamic>[])
            .whereType<Map>()
            .map(
              (item) => ReviewComment(
                id: item['id'] as String? ?? '',
                author: item['author'] as String? ?? '',
                message: item['message'] as String? ?? '',
                initials: item['initials'] as String? ?? '',
              ),
            )
            .toList();

    return ReviewRequest(
      id: map['id'] as String? ?? '',
      documentName: map['documentName'] as String? ?? '',
      requestedBy: map['requestedBy'] as String? ?? '',
      timeLabel: map['timeLabel'] as String? ?? '',
      status: map['status'] as String? ?? '',
      comments: comments,
    );
  }

  Map<String, dynamic> _roleToMap(RolePermission role) {
    return <String, dynamic>{
      'id': role.id,
      'name': role.name,
      'description': role.description,
      'usersCountLabel': role.usersCountLabel,
    };
  }

  RolePermission _roleFromMap(Map<String, dynamic> map) {
    return RolePermission(
      id: map['id'] as String? ?? '',
      name: map['name'] as String? ?? '',
      description: map['description'] as String? ?? '',
      usersCountLabel: map['usersCountLabel'] as String? ?? '',
    );
  }

  List<DocumentNode> _upsertRecentDocument({
    required String documentId,
    required String title,
    required String updatedLabel,
  }) {
    final updated = DocumentNode(
      id: documentId,
      name: title,
      path: 'Documentación / Guías',
      updatedLabel: updatedLabel,
      isFolder: false,
    );

    return <DocumentNode>[
      updated,
      ...state.recentDocuments.where((item) => item.id != documentId),
    ];
  }

  List<DocumentNode> _upsertListingDocument({
    required String documentId,
    required String title,
    required String updatedLabel,
  }) {
    final updated = DocumentNode(
      id: documentId,
      name: title,
      path: 'Documentación / Guías',
      updatedLabel: updatedLabel,
      isFolder: false,
    );

    final others = state.documentListing
        .where((item) => item.id != documentId)
        .toList();
    return <DocumentNode>[updated, ...others];
  }

  String _buildInitials(String value) {
    final parts = value
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2);
    return parts.map((part) => part[0].toUpperCase()).join();
  }

  static String _categoryFromPath(String path) {
    final segments = path
        .split('/')
        .map((segment) => segment.trim())
        .where((segment) => segment.isNotEmpty)
        .toList();
    if (segments.length >= 2) {
      return segments[1];
    }
    return segments.isNotEmpty ? segments.last : 'General';
  }

  static String _categoryFromBreadcrumb(String breadcrumb) {
    final segments = breadcrumb
        .split('â€º')
        .map((segment) => segment.trim())
        .where((segment) => segment.isNotEmpty)
        .toList();
    if (segments.length >= 2) {
      return segments[1];
    }
    return segments.isNotEmpty ? segments.last : 'General';
  }

  String _mapAuthError(FirebaseAuthException error) {
    switch (error.code) {
      case 'operation-not-allowed':
        return 'Email/contraseña no está habilitado en Firebase Auth.';
      case 'popup-closed-by-user':
        return 'Cerraste la ventana de Google antes de completar el login.';
      case 'cancelled-popup-request':
        return 'Ya hay una ventana de login abierta.';
      case 'account-exists-with-different-credential':
        return 'Ese correo ya existe con otro método de acceso.';
      case 'configuration-not-found':
        return 'Firebase Auth no está configurado correctamente para este proyecto.';
      case 'network-request-failed':
        return 'No pudimos conectarnos a Firebase. Revisá tu conexión.';
      case 'too-many-requests':
        return 'Demasiados intentos. Probá nuevamente en unos minutos.';
      case 'missing-password':
        return 'Ingresá una contraseña.';
      case 'missing-email':
        return 'Ingresá un correo electrónico.';
      case 'invalid-email':
        return 'El email no es válido.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Credenciales inválidas.';
      case 'email-already-in-use':
        return 'Ese email ya está registrado.';
      case 'weak-password':
        return 'La contraseña es demasiado débil.';
      default:
        final message = error.message?.trim();
        if (message == null || message.isEmpty || message == 'Error') {
          return 'Error de autenticación (${error.code}).';
        }
        return message;
    }
  }

  String _mapFirebaseError(FirebaseException error) {
    switch (error.code) {
      case 'permission-denied':
        return 'Firebase rechazó el acceso. Revisá las reglas de Firestore.';
      case 'unavailable':
        return 'Firebase no está disponible en este momento.';
      case 'failed-precondition':
        return 'Firestore todavía no está configurado para este proyecto.';
      case 'deadline-exceeded':
        return 'Firebase tardó demasiado en responder.';
      default:
        final message = error.message?.trim();
        if (message == null || message.isEmpty || message == 'Error') {
          return 'Error de Firebase (${error.code}).';
        }
        return message;
    }
  }

  String? _validateLoginInput({
    required String email,
    required String password,
  }) {
    if (email.trim().isEmpty) {
      return 'Ingresá tu correo electrónico.';
    }
    if (password.isEmpty) {
      return 'Ingresá tu contraseña.';
    }
    return null;
  }

  String? _validateRegisterInput({
    required String fullName,
    required String email,
    required String password,
  }) {
    if (fullName.trim().isEmpty) {
      return 'Ingresá tu nombre completo.';
    }
    final loginError = _validateLoginInput(email: email, password: password);
    if (loginError != null) {
      return loginError;
    }
    if (password.length < 6) {
      return 'La contraseña debe tener al menos 6 caracteres.';
    }
    return null;
  }
}

final appSessionProvider =
    NotifierProvider<AppSessionController, AppSessionState>(
      AppSessionController.new,
    );

/// Expone el usuario actual del shell autenticado.
final currentUserProvider = FutureProvider.family<AppUser, UiStateVariant>((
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

/// Expone acciones rápidas para el dashboard.
final dashboardActionsProvider =
    FutureProvider.family<List<DashboardItem>, UiStateVariant>((ref, variant) {
      final session = ref.watch(appSessionProvider);
      return resolveMockState<List<DashboardItem>>(
        variant: variant,
        success: () => session.dashboardActions,
        empty: () => <DashboardItem>[],
      );
    });

/// Expone documentos recientes del dashboard.
final recentDocumentsProvider =
    FutureProvider.family<List<DocumentNode>, UiStateVariant>((ref, variant) {
      final session = ref.watch(appSessionProvider);
      return resolveMockState<List<DocumentNode>>(
        variant: variant,
        success: () => session.recentDocuments,
        empty: () => <DocumentNode>[],
      );
    });

/// Expone el árbol del explorador documental.
final documentTreeProvider =
    FutureProvider.family<List<DocumentNode>, UiStateVariant>((ref, variant) {
      final session = ref.watch(appSessionProvider);
      return resolveMockState<List<DocumentNode>>(
        variant: variant,
        success: () => session.documentTree,
        empty: () => <DocumentNode>[],
      );
    });

/// Expone el listado principal del explorador documental.
final documentListingProvider =
    FutureProvider.family<List<DocumentNode>, UiStateVariant>((ref, variant) {
      final session = ref.watch(appSessionProvider);
      return resolveMockState<List<DocumentNode>>(
        variant: variant,
        success: () => session.documentListing,
        empty: () => <DocumentNode>[],
      );
    });

/// Expone el detalle visible de un documento.
final documentDetailProvider =
    FutureProvider.family<
      DocumentDetail,
      ({String id, UiStateVariant variant})
    >((ref, args) {
      final session = ref.watch(appSessionProvider);
      return resolveMockState<DocumentDetail>(
        variant: args.variant,
        success: () => session.documents[args.id] ?? MockData.documentDetail,
        empty: () => session.documents[args.id] ?? MockData.documentDetail,
      );
    });

/// Expone el contenido editable de un documento.
final editableDocumentProvider =
    FutureProvider.family<
      DocumentDetail,
      ({String id, UiStateVariant variant})
    >((ref, args) {
      final session = ref.watch(appSessionProvider);
      return resolveMockState<DocumentDetail>(
        variant: args.variant,
        success: () => session.documents[args.id] ?? MockData.documentDetail,
        empty: () => session.documents[args.id] ?? MockData.documentDetail,
      );
    });

/// Expone el historial de versiones de un documento.
final versionsProvider =
    FutureProvider.family<
      List<DocumentVersion>,
      ({String id, UiStateVariant variant})
    >((ref, args) {
      final session = ref.watch(appSessionProvider);
      return resolveMockState<List<DocumentVersion>>(
        variant: args.variant,
        success: () =>
            session.documentVersions[args.id] ?? const <DocumentVersion>[],
        empty: () => <DocumentVersion>[],
      );
    });

/// Expone revisiones pendientes.
final pendingReviewProvider =
    FutureProvider.family<List<ReviewRequest>, UiStateVariant>((ref, variant) {
      final session = ref.watch(appSessionProvider);
      return resolveMockState<List<ReviewRequest>>(
        variant: variant,
        success: () => session.pendingReviews,
        empty: () => <ReviewRequest>[],
      );
    });

/// Expone revisiones enviadas.
final submittedReviewProvider =
    FutureProvider.family<List<ReviewRequest>, UiStateVariant>((ref, variant) {
      final session = ref.watch(appSessionProvider);
      return resolveMockState<List<ReviewRequest>>(
        variant: variant,
        success: () => session.submittedReviews,
        empty: () => <ReviewRequest>[],
      );
    });

/// Expone revisiones completadas.
final completedReviewProvider =
    FutureProvider.family<List<ReviewRequest>, UiStateVariant>((ref, variant) {
      final session = ref.watch(appSessionProvider);
      return resolveMockState<List<ReviewRequest>>(
        variant: variant,
        success: () => session.completedReviews,
        empty: () => <ReviewRequest>[],
      );
    });

/// Expone el detalle de una revisión.
final reviewDetailProvider =
    FutureProvider.family<ReviewRequest, ({String id, UiStateVariant variant})>(
      (ref, args) {
        final session = ref.watch(appSessionProvider);
        return resolveMockState<ReviewRequest>(
          variant: args.variant,
          success: () => session.pendingReviews
              .followedBy(session.submittedReviews)
              .followedBy(session.completedReviews)
              .firstWhere(
                (review) => review.id == args.id,
                orElse: () => MockData.pendingReviewRequests.first,
              ),
          empty: () => MockData.pendingReviewRequests.first,
        );
      },
    );

/// Expone resultados de búsqueda.
final searchResultsProvider =
    FutureProvider.family<List<SearchResultItem>, UiStateVariant>((
      ref,
      variant,
    ) {
      final session = ref.watch(appSessionProvider);
      return resolveMockState<List<SearchResultItem>>(
        variant: variant,
        success: () => session.documentListing
            .where((item) => !item.isFolder)
            .map(
              (item) => SearchResultItem(
                id: item.id,
                title: item.name,
                location: 'En ${item.path}',
              ),
            )
            .toList(),
        empty: () => <SearchResultItem>[],
      );
    });

/// Expone el perfil de usuario.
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

/// Expone los roles y permisos del sistema.
final rolesProvider =
    FutureProvider.family<List<RolePermission>, UiStateVariant>((ref, variant) {
      final session = ref.watch(appSessionProvider);
      return resolveMockState<List<RolePermission>>(
        variant: variant,
        success: () => session.roles,
        empty: () => <RolePermission>[],
      );
    });

/// Expone los items de ajustes.
final settingsItemsProvider =
    FutureProvider.family<List<SettingsItem>, UiStateVariant>((ref, variant) {
      final session = ref.watch(appSessionProvider);
      return resolveMockState<List<SettingsItem>>(
        variant: variant,
        success: () => session.settings,
        empty: () => <SettingsItem>[],
      );
    });
