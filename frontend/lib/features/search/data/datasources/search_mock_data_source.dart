import 'package:monk_doc/features/search/data/datasources/search_remote_data_source.dart';
import 'package:monk_doc/shared/mocks/mock_data.dart';
import 'package:monk_doc/shared/models/search_result_item.dart';

/// Devuelve resultados mock de búsqueda.
class SearchMockDataSource implements SearchRemoteDataSource {
  @override
  Future<List<SearchResultItem>> searchDocuments() async =>
      MockData.searchResults;
}
