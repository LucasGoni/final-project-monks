import 'package:monk_doc/shared/models/document_detail.dart';

/// Define el contrato del editor markdown.
abstract class EditorRepository {
  Future<DocumentDetail> getEditableDocument(String documentId);
}
