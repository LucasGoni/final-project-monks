import 'package:monk_doc/shared/models/search_result_item.dart';

/// Define la interfaz futura para búsqueda remota.
abstract class SearchRemoteDataSource {
  Future<List<SearchResultItem>> searchDocuments();
}
