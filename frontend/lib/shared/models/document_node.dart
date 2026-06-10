import 'package:cloud_firestore/cloud_firestore.dart';


class DocumentNode {
  const DocumentNode({
    required this.id,
    required this.name,
    required this.path,
    required this.isFolder,
    this.parentId,
    this.children = const [],

    // datos de actualizacion
    this.updatedAt,
    this.updatedAtRaw,
    this.createdBy,

    // datos de propietario
    this.ownerId,
    this.status,
    this.folderScope,

    // datos de lock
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
  final String? updatedAt;
  final Timestamp? updatedAtRaw;
  final String? createdBy;
  final String? ownerId;
  final String? status;
  final String? folderScope;
  final bool isLocked;
  final String? lockedByUserId;
  final String? lockedByFullName;
  final DateTime? lockedAt;


  // lock real con expiración
  bool get isLockedValid {
    if (!isLocked || lockedAt == null) return false;

    final now = DateTime.now();
    return now.difference(lockedAt!) <= const Duration(hours: 1);
  }

  // si expiró
  bool get isLockExpired {
    if (!isLocked || lockedAt == null) return false;

    final now = DateTime.now();
    return now.difference(lockedAt!) > const Duration(hours: 1);
  }

  // texto UI de lock
  String? get lockLabel {
    if (!isLockedValid) return null;

    if (lockedByFullName == null || lockedByFullName!.isEmpty) {
      return 'En edición';
    }

    return 'En edición por $lockedByFullName';
  }

  String get updatedLabel {
    if (updatedAt == null || updatedAt!.isEmpty) return '';
    return updatedAt!;
  }

  // es del usuario actual
  bool isOwnedBy(String? userId) {
    return ownerId != null && ownerId == userId;
  }

  // está publicado (compartido)
  bool get isPublished {
    return status == 'Publicado';
  }

  // es una carpeta compartida
  bool get isSharedFolder => isFolder && folderScope == 'shared';

  // es una carpeta personal
  bool get isPersonalFolder => isFolder && !isSharedFolder;
}