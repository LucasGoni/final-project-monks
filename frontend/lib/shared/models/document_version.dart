import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:monk_doc/shared/utils/timestamp_utils.dart';

/// Representa una versión histórica de un documento.
class DocumentVersion {
  const DocumentVersion({
    required this.id,
    required this.versionLabel,
    required this.author,
    required this.createdAtLabel,
    required this.isCurrent,
    this.versionNumber,
    this.markdownContent,
    this.createdAt,
    this.baseVersionId,
  });

  final String id;
  final String versionLabel;
  final String author;
  final String createdAtLabel;
  final bool isCurrent;
  final int? versionNumber;
  final String? markdownContent;
  final Timestamp? createdAt;
  final String? baseVersionId;

  factory DocumentVersion.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot, {
    required bool isCurrent,
  }) {
    final data = snapshot.data() ?? <String, dynamic>{};
    final createdAt = data['createdAt'] as Timestamp?;

    return DocumentVersion(
      id: snapshot.id,
      versionLabel: data['versionLabel'] as String? ?? 'v1.0',
      author: data['author'] as String? ?? '',
      createdAtLabel: formatTimestampWithTime(createdAt),
      isCurrent: isCurrent,
      versionNumber: data['versionNumber'] as int?,
      markdownContent: data['markdownContent'] as String?,
      createdAt: createdAt,
      baseVersionId: data['baseVersionId'] as String?,
    );
  }

  /// Crea una copia parcial de una versión documental.
  DocumentVersion copyWith({
    String? id,
    String? versionLabel,
    String? author,
    String? createdAtLabel,
    bool? isCurrent,
    int? versionNumber,
    String? markdownContent,
    Timestamp? createdAt,
    String? baseVersionId,
  }) {
    return DocumentVersion(
      id: id ?? this.id,
      versionLabel: versionLabel ?? this.versionLabel,
      author: author ?? this.author,
      createdAtLabel: createdAtLabel ?? this.createdAtLabel,
      isCurrent: isCurrent ?? this.isCurrent,
      versionNumber: versionNumber ?? this.versionNumber,
      markdownContent: markdownContent ?? this.markdownContent,
      createdAt: createdAt ?? this.createdAt,
      baseVersionId: baseVersionId ?? this.baseVersionId,
    );
  }
}
