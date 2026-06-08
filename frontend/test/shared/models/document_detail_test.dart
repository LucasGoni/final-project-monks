import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monk_doc/shared/models/document_detail.dart';

DocumentDetail _document({
  String status = 'Borrador',
}) {
  final now = Timestamp.fromDate(DateTime(2025, 1, 1));
  final markdownContent = '# Doc';

  return DocumentDetail(
    id: 'doc-1',
    title: 'Doc',
    category: 'Docs',
    parentId: '',
    markdownContent: markdownContent,
    versionLabel: 'v1.0',
    createdAt: now,
    createdBy: 'Tester',
    updatedAt: now,
    updatedBy: 'Tester',
    status: status,
    ownerId: 'owner-1',
    ownerName: 'Owner',
    publishedMarkdownContent: status == 'Publicado' ? markdownContent : '',
  );
}

void main() {
  test('editorStatusLabel keeps published documents as published when content matches', () {
    expect(_document(status: 'Publicado').editorStatusLabel, 'Publicado');
  });

  test('editorStatusLabel maps published documents with edits to en edición', () {
    final document = _document(status: 'Publicado').copyWith(
      markdownContent: '# Doc actualizado',
    );

    expect(document.editorStatusLabel, 'En edición');
  });

  test('editorStatusLabel keeps non published status as is', () {
    expect(_document(status: 'Borrador').editorStatusLabel, 'Borrador');
  });
}
