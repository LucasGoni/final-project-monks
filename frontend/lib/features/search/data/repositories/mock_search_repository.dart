import 'package:monk_doc/features/search/data/datasources/search_remote_data_source.dart';
import 'package:monk_doc/features/search/domain/repositories/search_repository.dart';
import 'package:monk_doc/shared/models/search_result_item.dart';

/// Implementa el repositorio de búsqueda contra un datasource abstracto.
class MockSearchRepository implements SearchRepository {
  const MockSearchRepository(this._dataSource);

  final SearchRemoteDataSource _dataSource;

  @override
  Future<List<SearchResultItem>> searchDocuments() =>
      _dataSource.searchDocuments();
}
