import 'package:monk_doc/shared/models/document_detail.dart';
import 'package:monk_doc/shared/models/document_node.dart';

/// Define el contrato del explorador y visualización de documentos. Que (op) soporta el sist documental
//Árbol de carpetas y documentos, lista de documentos, detalle de documento
abstract class DocumentsRepository {
  Future<List<DocumentNode>> getTree();

  Future<List<DocumentNode>> getListing();
  
  Future<DocumentDetail> getDocumentById(String documentId);
}
