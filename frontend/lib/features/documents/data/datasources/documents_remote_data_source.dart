import 'package:monk_doc/shared/models/document_detail.dart';
import 'package:monk_doc/shared/models/document_node.dart';

/// Define la interfaz de lectura de documentos
abstract class DocumentsRemoteDataSource {
  Future<List<DocumentNode>> getTree();

  Future<List<DocumentNode>> getListing();

  Future<DocumentDetail> getDocumentById(String documentId);
}
