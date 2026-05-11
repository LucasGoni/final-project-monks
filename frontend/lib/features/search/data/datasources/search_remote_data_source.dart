import 'package:monk_doc/shared/models/search_result_item.dart';

abstract class SearchRemoteDataSource {
  Future<List<SearchResultItem>> searchDocuments(String query);
}
