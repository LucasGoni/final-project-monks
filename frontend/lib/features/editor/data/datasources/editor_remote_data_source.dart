import 'package:monk_doc/shared/models/document_detail.dart';

/// Define la interfaz futura para edición remota.
abstract class EditorRemoteDataSource {
  Future<DocumentDetail> getEditableDocument(String documentId);
}
