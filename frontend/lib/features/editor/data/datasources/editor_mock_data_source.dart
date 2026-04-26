import 'package:monk_doc/features/editor/data/datasources/editor_remote_data_source.dart';
import 'package:monk_doc/shared/mocks/mock_data.dart';
import 'package:monk_doc/shared/models/document_detail.dart';

/// Devuelve el documento editable mock.
class EditorMockDataSource implements EditorRemoteDataSource {
  @override
  Future<DocumentDetail> getEditableDocument(String documentId) async =>
      MockData.documentDetail;
}
