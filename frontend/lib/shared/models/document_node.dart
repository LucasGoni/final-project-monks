/// Modela carpetas y documentos dentro del explorador jerárquico.
class DocumentNode {
  const DocumentNode({
    required this.id,
    required this.name,
    required this.path,
    required this.updatedLabel,
    required this.isFolder,
    this.children = const <DocumentNode>[],
  });

  final String id;
  final String name;
  final String path;
  final String updatedLabel;
  final bool isFolder;
  final List<DocumentNode> children;

  /// Crea una copia parcial del nodo documental.
  DocumentNode copyWith({
    String? id,
    String? name,
    String? path,
    String? updatedLabel,
    bool? isFolder,
    List<DocumentNode>? children,
  }) {
    return DocumentNode(
      id: id ?? this.id,
      name: name ?? this.name,
      path: path ?? this.path,
      updatedLabel: updatedLabel ?? this.updatedLabel,
      isFolder: isFolder ?? this.isFolder,
      children: children ?? this.children,
    );
  }
}
