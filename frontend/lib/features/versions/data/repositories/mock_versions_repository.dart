import 'package:monk_doc/features/versions/data/datasources/versions_remote_data_source.dart';
import 'package:monk_doc/features/versions/domain/repositories/versions_repository.dart';
import 'package:monk_doc/shared/models/document_version.dart';

/// Implementa el repositorio de versiones contra un datasource abstracto.
class MockVersionsRepository implements VersionsRepository {
  const MockVersionsRepository(this._dataSource);

  final VersionsRemoteDataSource _dataSource;

  @override
  Future<List<DocumentVersion>> getVersions(String documentId) =>
      _dataSource.getVersions(documentId);
}
