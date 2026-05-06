import 'package:monk_doc/features/search/data/datasources/search_remote_data_source.dart';
import 'package:monk_doc/shared/mocks/mock_data.dart';
import 'package:monk_doc/shared/models/search_result_item.dart';

/// Devuelve resultados mock de búsqueda.
/// Se generan a partir de los documentos existentes en MockData.
class SearchMockDataSource implements SearchRemoteDataSource {
  @override
  Future<List<SearchResultItem>> searchDocuments() async {
    return MockData.documentListing
        .where((item) => !item.isFolder)
        .map(
          (item) => SearchResultItem(
            id: item.id,
            title: item.name,
            location: 'En ${item.path}',
          ),
        )
        .toList();
  }
}
