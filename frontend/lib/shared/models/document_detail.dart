/// Reune el contenido y metadatos necesarios para ver un documento.
class DocumentDetail {
  const DocumentDetail({
    required this.id,
    required this.title,
    required this.breadcrumb,
    required this.versionLabel,
    required this.updatedByLabel,
    required this.markdownContent,
    this.status = 'Borrador',
    this.categoryLabel = 'General',
    this.ownerId = '',
    this.ownerName = 'Sin owner',
  });

  final String id;
  final String title;
  final String breadcrumb;
  final String versionLabel;
  final String updatedByLabel;
  final String markdownContent;
  final String status;
  final String categoryLabel;
  final String ownerId;
  final String ownerName;

  /// Crea una copia parcial del detalle documental.
  DocumentDetail copyWith({
    String? id,
    String? title,
    String? breadcrumb,
    String? versionLabel,
    String? updatedByLabel,
    String? markdownContent,
    String? status,
    String? categoryLabel,
    String? ownerId,
    String? ownerName,
  }) {
    return DocumentDetail(
      id: id ?? this.id,
      title: title ?? this.title,
      breadcrumb: breadcrumb ?? this.breadcrumb,
      versionLabel: versionLabel ?? this.versionLabel,
      updatedByLabel: updatedByLabel ?? this.updatedByLabel,
      markdownContent: markdownContent ?? this.markdownContent,
      status: status ?? this.status,
      categoryLabel: categoryLabel ?? this.categoryLabel,
      ownerId: ownerId ?? this.ownerId,
      ownerName: ownerName ?? this.ownerName,
    );
  }
}
