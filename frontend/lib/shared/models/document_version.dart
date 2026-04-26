/// Representa una versión histórica de un documento.
class DocumentVersion {
  const DocumentVersion({
    required this.id,
    required this.versionLabel,
    required this.author,
    required this.createdAtLabel,
    required this.isCurrent,
  });

  final String id;
  final String versionLabel;
  final String author;
  final String createdAtLabel;
  final bool isCurrent;

  /// Crea una copia parcial de una versión documental.
  DocumentVersion copyWith({
    String? id,
    String? versionLabel,
    String? author,
    String? createdAtLabel,
    bool? isCurrent,
  }) {
    return DocumentVersion(
      id: id ?? this.id,
      versionLabel: versionLabel ?? this.versionLabel,
      author: author ?? this.author,
      createdAtLabel: createdAtLabel ?? this.createdAtLabel,
      isCurrent: isCurrent ?? this.isCurrent,
    );
  }
}
