import 'package:monk_doc/features/versions/data/datasources/versions_remote_data_source.dart';
import 'package:monk_doc/shared/mocks/mock_data.dart';
import 'package:monk_doc/shared/models/document_version.dart';

/// Expone versiones mock mientras no exista backend.
class VersionsMockDataSource implements VersionsRemoteDataSource {
  @override
  Future<List<DocumentVersion>> getVersions(String documentId) async =>
      MockData.versions;
}
