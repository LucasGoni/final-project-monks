import 'package:cloud_firestore/cloud_firestore.dart';

class DocumentNode {
  const DocumentNode({
    required this.id,
    required this.name,
    required this.path,
    required this.isFolder,
    this.parentId,
    this.children = const [],

    // ✅ datos raw
    this.updatedAt,
    this.updatedAtRaw,
    this.createdBy,

    // ✅ ✅ NUEVO (NO rompe nada)
    this.ownerId,
    this.status,
    this.folderScope,

    // 🔒 lock raw
    this.isLocked = false,
    this.lockedByUserId,
    this.lockedByFullName,
    this.lockedAt,
  });

  final String id;
  final String name;
  final String path;
  final bool isFolder;
  final String? parentId;
  final List<DocumentNode> children;

  /// 📅 UI (string armado)
  final String? updatedAt;

  /// 🧠 lógica real
  final Timestamp? updatedAtRaw;

  final String? createdBy;

  // ✅ ✅ NUEVO (para filtros y permisos)
  final String? ownerId;
  final String? status;
  final String? folderScope;

  /// 🔒 RAW STATE desde Firestore
  final bool isLocked;
  final String? lockedByUserId;
  final String? lockedByFullName;
  final DateTime? lockedAt;

  // =======================================================
  // ✅ 🔥 LÓGICA CENTRALIZADA (CLAVE)
  // =======================================================

  /// 🔒 lock real con expiración
  bool get isLockedValid {
    if (!isLocked || lockedAt == null) return false;

    final now = DateTime.now();
    return now.difference(lockedAt!) <= const Duration(hours: 1);
  }

  /// ⏳ si expiró
  bool get isLockExpired {
    if (!isLocked || lockedAt == null) return false;

    final now = DateTime.now();
    return now.difference(lockedAt!) > const Duration(hours: 1);
  }

  /// 🔒 texto UI de lock
  String? get lockLabel {
    if (!isLockedValid) return null;

    if (lockedByFullName == null || lockedByFullName!.isEmpty) {
      return 'En edición';
    }

    return 'En edición por $lockedByFullName';
  }

  /// 📅 label final UI
  String get updatedLabel {
    if (updatedAt == null || updatedAt!.isEmpty) return '';
    return updatedAt!;
  }

  // =======================================================
  // ✅ 🔥 HELPERS NUEVOS (OPCIONAL PERO RECOMENDADO)
  // =======================================================

  /// 👤 es del usuario actual
  bool isOwnedBy(String? userId) {
    return ownerId != null && ownerId == userId;
  }

  /// 📄 está publicado (compartido)
  bool get isPublished {
    return status == 'Publicado';
  }

  bool get isSharedFolder {
    return (folderScope ?? '').trim().toLowerCase() == 'shared';
  }

  bool get isPersonalFolder => !isSharedFolder;
} 
