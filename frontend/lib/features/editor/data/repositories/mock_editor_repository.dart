import 'package:monk_doc/features/editor/data/datasources/editor_remote_data_source.dart';
import 'package:monk_doc/features/editor/domain/repositories/editor_repository.dart';
import 'package:monk_doc/shared/models/document_detail.dart';

/// Implementa el repositorio del editor contra un datasource abstracto.
class MockEditorRepository implements EditorRepository {
  const MockEditorRepository(this._dataSource);

  final EditorRemoteDataSource _dataSource;

  @override
  Future<DocumentDetail> getEditableDocument(String documentId) =>
      _dataSource.getEditableDocument(documentId);
}
