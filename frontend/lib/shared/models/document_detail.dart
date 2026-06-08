import 'package:cloud_firestore/cloud_firestore.dart';

/// Reúne el contenido y metadatos necesarios para ver y editar un documento.
/// ✅ Representa 1:1 el esquema real del documento en Firestore.
class DocumentDetail {
  const DocumentDetail({
    required this.id,
    required this.title,
    required this.category,
    required this.parentId,
    required this.markdownContent,
    required this.versionLabel,
    required this.createdAt,
    required this.createdBy,
    required this.updatedAt,
    required this.updatedBy,
    this.status = 'Borrador',
    this.ownerId = '',
    this.ownerName = '',
    this.publishedMarkdownContent = '',
    this.publishedVersionId,

    // 🔒 Lock de edición
    this.isLocked = false,
    this.lockedByUserId,
    this.lockedByFullName,
    this.lockedAt,
  });

  final String id;
  final String title;
  final String category;
  final String parentId;
  final String markdownContent;
  final String versionLabel;
  final Timestamp createdAt;
  final String createdBy;
  final Timestamp updatedAt;
  final String updatedBy;
  final String status;
  final String ownerId;
  final String ownerName;
  final String publishedMarkdownContent;
  final String? publishedVersionId;

  // 🔒 Estado de edición
  final bool isLocked;
  final String? lockedByUserId;
  final String? lockedByFullName;
  final Timestamp? lockedAt;

  // ---------------------------------------------------------------------------
  // 🔄 Firestore mapping
  // ---------------------------------------------------------------------------

  factory DocumentDetail.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data() ?? <String, dynamic>{};

    return DocumentDetail(
      id: snapshot.id,
      title: data['title'] as String? ?? '',
      category: data['category'] as String? ?? '',
      parentId: data['parentId'] as String? ?? '',
      markdownContent: data['markdownContent'] as String? ?? '',
      versionLabel: data['versionLabel'] as String? ?? 'v1.0',
      createdAt: data['createdAt'] as Timestamp? ?? Timestamp.now(),
      createdBy: data['createdBy'] as String? ?? '',
      updatedAt: data['updatedAt'] as Timestamp? ?? Timestamp.now(),
      updatedBy: data['updatedBy'] as String? ?? '',
      status: data['status'] as String? ?? 'Borrador',
      ownerId: data['ownerId'] as String? ?? '',
      ownerName: data['ownerName'] as String? ?? '',
      publishedMarkdownContent: data['publishedMarkdownContent'] as String? ?? '',
      publishedVersionId: data['publishedVersionId'] as String?,

      // 🔒 Lock
      isLocked: data['isLocked'] as bool? ?? false,
      lockedByUserId: data['lockedByUserId'] as String?,
      lockedByFullName: data['lockedByFullName'] as String?,
      lockedAt: data['lockedAt'] as Timestamp?,
    );
  }

  Map<String, dynamic> toFirestore() {
    return <String, dynamic>{
      'title': title,
      'category': category,
      'parentId': parentId,
      'markdownContent': markdownContent,
      'versionLabel': versionLabel,
      'createdAt': createdAt,
      'createdBy': createdBy,
      'updatedAt': updatedAt,
      'updatedBy': updatedBy,
      'status': status,
      'ownerId': ownerId,
      'ownerName': ownerName,
      'publishedMarkdownContent': publishedMarkdownContent,
      'publishedVersionId': publishedVersionId,

      // 🔒 Lock
      'isLocked': isLocked,
      'lockedByUserId': lockedByUserId,
      'lockedByFullName': lockedByFullName,
      'lockedAt': lockedAt,
    };
  }

  // ---------------------------------------------------------------------------
  // 🧬 Inmutabilidad
  // ---------------------------------------------------------------------------

  DocumentDetail copyWith({
    String? id,
    String? title,
    String? category,
    String? parentId,
    String? markdownContent,
    String? versionLabel,
    Timestamp? createdAt,
    String? createdBy,
    Timestamp? updatedAt,
    String? updatedBy,
    String? status,
    String? ownerId,
    String? ownerName,
    String? publishedMarkdownContent,
    String? publishedVersionId,

    // 🔒 Lock
    bool? isLocked,
    String? lockedByUserId,
    String? lockedByFullName,
    Timestamp? lockedAt,
  }) {
    return DocumentDetail(
      id: id ?? this.id,
      title: title ?? this.title,
      category: category ?? this.category,
      parentId: parentId ?? this.parentId,
      markdownContent: markdownContent ?? this.markdownContent,
      versionLabel: versionLabel ?? this.versionLabel,
      createdAt: createdAt ?? this.createdAt,
      createdBy: createdBy ?? this.createdBy,
      updatedAt: updatedAt ?? this.updatedAt,
      updatedBy: updatedBy ?? this.updatedBy,
      status: status ?? this.status,
      ownerId: ownerId ?? this.ownerId,
      ownerName: ownerName ?? this.ownerName,
      publishedMarkdownContent: publishedMarkdownContent ?? this.publishedMarkdownContent,
      publishedVersionId: publishedVersionId ?? this.publishedVersionId,

      // 🔒 Lock
      isLocked: isLocked ?? this.isLocked,
      lockedByUserId: lockedByUserId ?? this.lockedByUserId,
      lockedByFullName: lockedByFullName ?? this.lockedByFullName,
      lockedAt: lockedAt ?? this.lockedAt,
    );
  }
  // =======================================================
  // 🔒 LÓGICA DERIVADA DE LOCK (CLAVE)
  // =======================================================

  /// 🔒 lock válido (NO expirado)
  bool get isLockedValid {
    if (!isLocked || lockedAt == null) return false;

    final now = DateTime.now();
    final lockDate = lockedAt!.toDate();

    return now.difference(lockDate) <= const Duration(hours: 1);
  }

  /// ⏳ lock expirado
  bool get isLockExpired {
    if (!isLocked || lockedAt == null) return false;

    final now = DateTime.now();
    final lockDate = lockedAt!.toDate();

    return now.difference(lockDate) > const Duration(hours: 1);
  }

  /// 🔒 texto para UI
  String? get lockLabel {
    if (!isLockedValid) return null;

    if (lockedByFullName == null || lockedByFullName!.isEmpty) {
      return 'En edición';
    }

    return 'En edición por $lockedByFullName';
  }

  /// 📝 estado visible cuando el documento se abre para editarlo.
  String get editorStatusLabel {
    if (isCurrentContentPublished) {
      return 'Publicado';
    }

    if (status == 'Publicado') {
      return 'En edición';
    }

    return status;
  }

  bool get isCurrentContentPublished {
    if (status != 'Publicado') {
      return false;
    }

    final publishedContent = publishedMarkdownContent.trim();
    if (publishedContent.isEmpty) {
      return true;
    }

    return markdownContent.trim() == publishedContent;
  }

 // Helper: ¿el documento pertenece al usuario?
  bool isOwnedBy(String userId) => ownerId == userId;
}
