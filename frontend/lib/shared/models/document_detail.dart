/// Reúne el contenido y metadatos necesarios para ver un documento.
class DocumentDetail {
  const DocumentDetail({
    required this.id,
    required this.title,
    required this.breadcrumb,
    required this.versionLabel,
    required this.updatedByLabel,
    required this.markdownContent,
  });

  final String id;
  final String title;
  final String breadcrumb;
  final String versionLabel;
  final String updatedByLabel;
  final String markdownContent;

  /// Crea una copia parcial del detalle documental.
  DocumentDetail copyWith({
    String? id,
    String? title,
    String? breadcrumb,
    String? versionLabel,
    String? updatedByLabel,
    String? markdownContent,
  }) {
    return DocumentDetail(
      id: id ?? this.id,
      title: title ?? this.title,
      breadcrumb: breadcrumb ?? this.breadcrumb,
      versionLabel: versionLabel ?? this.versionLabel,
      updatedByLabel: updatedByLabel ?? this.updatedByLabel,
      markdownContent: markdownContent ?? this.markdownContent,
    );
  }
}
