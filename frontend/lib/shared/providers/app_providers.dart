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

/// Modela el estado mutable del MVP en memoria.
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
  factory AppSessionState.initial() {
    return AppSessionState(
      isAuthenticated: true,
      currentUser: MockData.currentUser,
      dashboardActions: MockData.dashboardActions,
      documentTree: MockData.documentTree,
      documentListing: MockData.documentListing,
      recentDocuments: MockData.recentDocuments,
      documents: <String, DocumentDetail>{
        MockData.documentDetail.id: MockData.documentDetail,
        for (final item in MockData.documentListing.where(
          (item) => !item.isFolder,
        ))
          item.id: DocumentDetail(
            id: item.id,
            title: item.name,
            breadcrumb: item.path.replaceAll(' / ', ' › '),
            versionLabel: 'Versión 1 (actual)',
            updatedByLabel: item.updatedLabel,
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

/// Controla las mutaciones en memoria del MVP.
class AppSessionController extends Notifier<AppSessionState> {
  @override
  AppSessionState build() => AppSessionState.initial();

  /// Marca la sesión mock como iniciada.
  void login() {
    state = state.copyWith(isAuthenticated: true);
  }

  /// Marca la sesión mock como cerrada.
  void logout() {
    state = state.copyWith(isAuthenticated: false);
  }

  /// Actualiza los datos visibles del perfil actual.
  void updateProfile({required String fullName, required String email}) {
    state = state.copyWith(
      currentUser: state.currentUser.copyWith(
        fullName: fullName,
        email: email,
        initials: _buildInitials(fullName),
      ),
    );
  }

  /// Agrega una carpeta nueva al explorador y al árbol lateral.
  void createFolder(String name) {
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
  }

  /// Crea un documento nuevo y lo deja disponible para abrir/editar.
  DocumentDetail createDocument(String name) {
    final normalizedName = name.trim().endsWith('.md')
        ? name.trim()
        : '${name.trim()}.md';
    final id = 'doc-${DateTime.now().millisecondsSinceEpoch}';
    final detail = DocumentDetail(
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

    return detail;
  }

  /// Guarda el contenido actual de un documento y genera nueva versión.
  void saveDocument({required String documentId, required String markdown}) {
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
  }

  /// Envía un documento a revisión y crea la solicitud pendiente.
  void sendDocumentToReview(String documentId) {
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
  }

  /// Aprueba una revisión y la mueve a completadas.
  void approveReview(String reviewId) {
    final review = _takeReviewFromPending(reviewId);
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
  }

  /// Rechaza una revisión y la mueve a completadas.
  void rejectReview(String reviewId) {
    final review = _takeReviewFromPending(reviewId);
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

  ReviewRequest? _takeReviewFromPending(String reviewId) {
    for (final review in state.pendingReviews) {
      if (review.id == reviewId) {
        return review;
      }
    }
    return null;
  }

  String _buildInitials(String value) {
    final parts = value
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2);
    return parts.map((part) => part[0].toUpperCase()).join();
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
          success: () =>
              _findReviewById(session, args.id) ??
              MockData.pendingReviewRequests.first,
          empty: () =>
              _findReviewById(session, args.id) ??
              MockData.pendingReviewRequests.first,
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

ReviewRequest? _findReviewById(AppSessionState session, String reviewId) {
  for (final item in <ReviewRequest>[
    ...session.pendingReviews,
    ...session.submittedReviews,
    ...session.completedReviews,
  ]) {
    if (item.id == reviewId) {
      return item;
    }
  }
  return null;
}
