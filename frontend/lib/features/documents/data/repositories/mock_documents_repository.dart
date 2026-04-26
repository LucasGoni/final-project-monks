import 'package:monk_doc/features/documents/data/datasources/documents_remote_data_source.dart';
import 'package:monk_doc/features/documents/domain/repositories/documents_repository.dart';
import 'package:monk_doc/shared/models/document_detail.dart';
import 'package:monk_doc/shared/models/document_node.dart';

/// Implementa el repositorio de documentos contra un datasource abstracto.
class MockDocumentsRepository implements DocumentsRepository {
  const MockDocumentsRepository(this._dataSource);

  final DocumentsRemoteDataSource _dataSource;

  @override
  Future<DocumentDetail> getDocumentById(String documentId) =>
      _dataSource.getDocumentById(documentId);

  @override
  Future<List<DocumentNode>> getListing() => _dataSource.getListing();

  @override
  Future<List<DocumentNode>> getTree() => _dataSource.getTree();
}
