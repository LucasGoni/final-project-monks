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

/// Centraliza los mocks usados por el MVP visual.
abstract final class MockData {
  static const currentUser = AppUser(
    id: 'u1',
    fullName: 'Juan Pérez',
    email: 'juan@monkdoc.com',
    role: 'Administrador',
    initials: 'JP',
    memberSince: 'Abril 2024',
  );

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
    DashboardItem(
      id: 'create',
      title: 'Crear documento',
      description: 'Comenzá un nuevo documento.',
      iconKey: 'create',
    ),
  ];

  static const documentTree = <DocumentNode>[
    DocumentNode(
      id: 'root-docs',
      name: 'Documentación',
      path: 'Documentación',
      updatedLabel: 'Actualizado hoy',
      isFolder: true,
      children: <DocumentNode>[
        DocumentNode(
          id: 'folder-guides',
          name: 'Guías',
          path: 'Documentación / Guías',
          updatedLabel: 'Actualizado hace 1 día',
          isFolder: true,
        ),
        DocumentNode(
          id: 'folder-processes',
          name: 'Procesos',
          path: 'Documentación / Procesos',
          updatedLabel: 'Actualizado hace 2 días',
          isFolder: true,
        ),
        DocumentNode(
          id: 'folder-projects',
          name: 'Proyectos',
          path: 'Documentación / Proyectos',
          updatedLabel: 'Actualizado hace 3 días',
          isFolder: true,
        ),
        DocumentNode(
          id: 'folder-resources',
          name: 'Recursos',
          path: 'Documentación / Recursos',
          updatedLabel: 'Actualizado hace 1 semana',
          isFolder: true,
        ),
      ],
    ),
  ];

  static const documentListing = <DocumentNode>[
    DocumentNode(
      id: 'folder-guides',
      name: 'Guías',
      path: 'Documentación / Guías',
      updatedLabel: 'Actualizado hace 1 día',
      isFolder: true,
    ),
    DocumentNode(
      id: 'folder-processes',
      name: 'Procesos',
      path: 'Documentación / Procesos',
      updatedLabel: 'Actualizado hace 2 días',
      isFolder: true,
    ),
    DocumentNode(
      id: 'doc-ga4',
      name: 'Introducción a MonkDoc.md',
      path: 'Documentación / Guías',
      updatedLabel: 'Actualizado hoy',
      isFolder: false,
    ),
    DocumentNode(
      id: 'doc-rules',
      name: 'Normas de documentación.md',
      path: 'Documentación / Guías',
      updatedLabel: 'Actualizado hace 1 semana',
      isFolder: false,
    ),
  ];

  static const recentDocuments = <DocumentNode>[
    DocumentNode(
      id: 'doc-ga4',
      name: 'Guía de Implementación GA4.md',
      path: 'Documentación / Guías',
      updatedLabel: 'Actualizado hace 2 horas',
      isFolder: false,
    ),
  ];

  static const documentDetail = DocumentDetail(
    id: 'doc-ga4',
    title: 'Guía de Implementación GA4.md',
    breadcrumb: 'Documentación › Guías',
    versionLabel: 'Versión 4 (actual)',
    updatedByLabel: 'Actualizado hace 2 horas por Juan Pérez',
    markdownContent: '''
# Guía de Implementación GA4

Esta guía describe los pasos necesarios para implementar Google Analytics 4 en nuestros proyectos.

## 1. Creación de cuenta

1. Ingresar a Analytics.
2. Crear nueva propiedad GA4.
3. Configurar flujo de datos.

## 2. Configuración básica

- Medición mejorada
- Eventos clave
''',
  );

  static const versions = <DocumentVersion>[
    DocumentVersion(
      id: 'v4',
      versionLabel: 'Versión 4',
      author: 'Juan Pérez',
      createdAtLabel: 'hace 2 horas',
      isCurrent: true,
    ),
    DocumentVersion(
      id: 'v3',
      versionLabel: 'Versión 3',
      author: 'María Gómez',
      createdAtLabel: 'hace 1 día',
      isCurrent: false,
    ),
    DocumentVersion(
      id: 'v2',
      versionLabel: 'Versión 2',
      author: 'Lucas Torres',
      createdAtLabel: 'hace 2 días',
      isCurrent: false,
    ),
    DocumentVersion(
      id: 'v1',
      versionLabel: 'Versión 1',
      author: 'Juan Pérez',
      createdAtLabel: 'hace 1 semana',
      isCurrent: false,
    ),
  ];

  static const pendingReviewRequests = <ReviewRequest>[
    ReviewRequest(
      id: 'r1',
      documentName: 'Guía de Implementación GA4.md',
      requestedBy: 'Juan Pérez',
      timeLabel: 'Hace 2 horas',
      status: 'Pendiente',
      comments: <ReviewComment>[
        ReviewComment(
          id: 'c1',
          author: 'María Gómez',
          message:
              'Punto 2.1: Deberíamos agregar más detalles en la sección 4.',
          initials: 'MG',
        ),
        ReviewComment(
          id: 'c2',
          author: 'Lucas Torres',
          message: 'De acuerdo, lo actualizaré en la versión 4.',
          initials: 'LT',
        ),
      ],
    ),
    ReviewRequest(
      id: 'r2',
      documentName: 'Proceso de Auditoría Interna.md',
      requestedBy: 'María Gómez',
      timeLabel: 'Hace 1 día',
      status: 'Pendiente',
    ),
  ];

  static const submittedReviewRequests = <ReviewRequest>[
    ReviewRequest(
      id: 'r3',
      documentName: 'Plan de Medición Q2.md',
      requestedBy: 'Lucas Torres',
      timeLabel: 'Hace 3 días',
      status: 'Enviada',
    ),
  ];

  static const completedReviewRequests = <ReviewRequest>[
    ReviewRequest(
      id: 'r4',
      documentName: 'Playbook de Onboarding.md',
      requestedBy: 'Carla Ruiz',
      timeLabel: 'Hace 1 semana',
      status: 'Aprobada',
    ),
  ];

  static const searchResults = <SearchResultItem>[
    SearchResultItem(
      id: 's1',
      title: 'Guía de Implementación GA4.md',
      location: 'En Documentación / Guías',
    ),
    SearchResultItem(
      id: 's2',
      title: 'Plan de Medición Q2.md',
      location: 'En Documentación / Proyectos',
    ),
    SearchResultItem(
      id: 's3',
      title: 'Introducción a MonkDoc.md',
      location: 'En Documentación / Guías',
    ),
  ];

  static const roles = <RolePermission>[
    RolePermission(
      id: 'admin',
      name: 'Administrador',
      description: 'Acceso completo al sistema.',
      usersCountLabel: '3 usuarios',
    ),
    RolePermission(
      id: 'editor',
      name: 'Editor',
      description: 'Puede crear y editar documentos.',
      usersCountLabel: '5 usuarios',
    ),
    RolePermission(
      id: 'reviewer',
      name: 'Revisor',
      description: 'Puede revisar y aprobar documentos.',
      usersCountLabel: '2 usuarios',
    ),
    RolePermission(
      id: 'reader',
      name: 'Lector',
      description: 'Solo puede ver documentos.',
      usersCountLabel: '8 usuarios',
    ),
  ];

  static const settings = <SettingsItem>[
    SettingsItem(id: 'profile', title: 'Perfil', leadingLabel: '👤'),
    SettingsItem(
      id: 'notifications',
      title: 'Notificaciones',
      leadingLabel: '🔔',
    ),
    SettingsItem(id: 'security', title: 'Seguridad', leadingLabel: '🔒'),
    SettingsItem(
      id: 'appearance',
      title: 'Apariencia',
      leadingLabel: '◐',
      trailingText: 'Oscuro',
    ),
    SettingsItem(id: 'about', title: 'Acerca de MonkDoc', leadingLabel: 'ⓘ'),
  ];
}
