import 'package:monk_doc/shared/models/document_version.dart';

/// Define el contrato del módulo de versionado.
abstract class VersionsRepository {
  Future<List<DocumentVersion>> getVersions(String documentId);
}
