import 'package:monk_doc/features/documents/data/datasources/documents_remote_data_source.dart';
import 'package:monk_doc/shared/mocks/mock_data.dart';
import 'package:monk_doc/shared/models/document_detail.dart';
import 'package:monk_doc/shared/models/document_node.dart';

/// Expone documentos mock mientras no exista backend.
class DocumentsMockDataSource implements DocumentsRemoteDataSource {
  @override
  Future<DocumentDetail> getDocumentById(String documentId) async =>
      MockData.documentDetail;

  @override
  Future<List<DocumentNode>> getListing() async => MockData.documentListing;

  @override
  Future<List<DocumentNode>> getTree() async => MockData.documentTree;
}
