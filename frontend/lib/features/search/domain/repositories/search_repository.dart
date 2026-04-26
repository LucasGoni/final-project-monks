import 'package:monk_doc/shared/models/search_result_item.dart';

/// Define el contrato de búsqueda documental.
abstract class SearchRepository {
  Future<List<SearchResultItem>> searchDocuments();
}
