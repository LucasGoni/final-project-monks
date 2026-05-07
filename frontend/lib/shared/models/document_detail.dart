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

  // ---------------------------------------------------------------------------
  // 🔄 Firestore mapping
  // ---------------------------------------------------------------------------

  /// ✅ Convierte Firestore → DocumentDetail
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
    );
  }

  /// ✅ Convierte DocumentDetail → Firestore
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
    );
  }
}