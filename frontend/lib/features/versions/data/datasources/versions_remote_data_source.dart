import 'package:monk_doc/shared/models/document_version.dart';

/// Define la interfaz futura para versionado remoto.
abstract class VersionsRemoteDataSource {
  Future<List<DocumentVersion>> getVersions(String documentId);
}
