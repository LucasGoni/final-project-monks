class DocumentNode {
  const DocumentNode({
    required this.id,
    required this.name,
    required this.path,
    required this.isFolder,
    this.parentId,
    this.children = const [],
    this.updatedAt,
    this.createdBy,
  });

  final String id;
  final String name;
  final String path;
  final bool isFolder;
  final String? parentId;
  final List<DocumentNode> children;
  final String? updatedAt;
  final String? createdBy;

  /// Label derivado para UI (NO estado)
  String get updatedLabel {
    if (updatedAt == null || updatedAt!.isEmpty) return '';
    return 'Actualizado $updatedAt';
  }
}