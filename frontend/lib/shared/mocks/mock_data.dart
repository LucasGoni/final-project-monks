import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:monk_doc/shared/models/app_user.dart';
import 'package:monk_doc/shared/models/dashboard_item.dart';
import 'package:monk_doc/shared/models/document_detail.dart';
import 'package:monk_doc/shared/models/document_node.dart';
import 'package:monk_doc/shared/models/document_version.dart';
import 'package:monk_doc/shared/models/review_request.dart';
import 'package:monk_doc/shared/models/role_permission.dart';
import 'package:monk_doc/shared/models/settings_item.dart';

/// Centraliza los mocks usados por el MVP visual.
/// ⚠️ NO representa usuarios reales autenticados.
abstract final class MockData {
  // ---------------------------------------------------------------------------
  // Usuario (NEUTRO, para estado inicial y UI)
  // ---------------------------------------------------------------------------
  static const currentUser = AppUser(
    id: '',
    email: '',
    fullName: '',
    role: '',
    memberSince: '', initials: '',
  );

  // ---------------------------------------------------------------------------
  // Dashboard
  // ---------------------------------------------------------------------------
  static const dashboardActions = <DashboardItem>[
    DashboardItem(
      id: 'docs',
      title: 'Mis documentos',
      description: 'Accedé a toda tu documentación.',
      iconKey: 'document',
    ),
    DashboardItem(
      id: 'search',
      title: 'Buscar documentación',
      description: 'Encontrá lo que necesitás.',
      iconKey: 'search',
    ),
  ];

  // ---------------------------------------------------------------------------
  // Documento (alineado con DocumentDetail real)
  // ---------------------------------------------------------------------------
  static final documentDetail = DocumentDetail(
    id: 'doc-ga4',
    title: 'Guía de Implementación GA4.md',
    category: 'Guías',
    parentId: 'folder-guides',
    markdownContent: '''
# Guía de Implementación GA4 (Mock)
Contenido de ejemplo
''',
    versionLabel: 'v4.0',
    createdAt: Timestamp.fromDate(
      DateTime.now().subtract(const Duration(days: 7)),
    ),
    createdBy: 'Sistema',
    updatedAt: Timestamp.fromDate(
      DateTime.now().subtract(const Duration(hours: 2)),
    ),
    updatedBy: 'Sistema',
  );

  // ---------------------------------------------------------------------------
  // Explorador
  // ---------------------------------------------------------------------------
  static const documentListing = <DocumentNode>[
    DocumentNode(
      id: 'doc-ga4',
      name: 'Guía de Implementación GA4.md',
      path: 'Documentación / Guías',
      isFolder: false,
      updatedAt: 'Hace 2 horas',
    ),
  ];

  static const documentTree = <DocumentNode>[
    DocumentNode(
      id: 'folder-guides',
      name: 'Guías',
      path: 'Documentación / Guías',
      isFolder: true,
      updatedAt: 'Hoy',
      children: documentListing,
    ),
  ];

  static const recentDocuments = documentListing;

  // ---------------------------------------------------------------------------
  // Versiones
  // ---------------------------------------------------------------------------
  static const versions = <DocumentVersion>[
    DocumentVersion(
      id: 'v4',
      versionLabel: 'Versión 4',
      author: 'Sistema',
      createdAtLabel: 'Hace 2 horas',
      isCurrent: true,
    ),
    DocumentVersion(
      id: 'v3',
      versionLabel: 'Versión 3',
      author: 'Sistema',
      createdAtLabel: 'Hace 1 día',
      isCurrent: false,
    ),
  ];

  // ---------------------------------------------------------------------------
  // Reviews / permisos / settings
  // ---------------------------------------------------------------------------
  static const pendingReviewRequests = <ReviewRequest>[];
  static const submittedReviewRequests = <ReviewRequest>[];
  static const completedReviewRequests = <ReviewRequest>[];
  static const roles = <RolePermission>[];
  static const settings = <SettingsItem>[];
}