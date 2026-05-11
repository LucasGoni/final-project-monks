import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:monk_doc/features/search/data/datasources/search_remote_data_source.dart';
import 'package:monk_doc/shared/mocks/mock_data.dart';
import 'package:monk_doc/shared/models/search_result_item.dart';

/// 🔍 Search HÍBRIDO
/// - Usa MockData para los datos visibles
/// - Usa Firestore REAL solo para obtener el DocumentSnapshot
/// - Compatible con paginación (snapshot obligatorio)
class SearchMockDataSource implements SearchRemoteDataSource {
  final FirebaseFirestore firestore;

  SearchMockDataSource(this.firestore);

  @override
  Future<List<SearchResultItem>> searchDocuments(String query) async {
    final normalizedQuery = query.trim().toLowerCase();
    final results = <SearchResultItem>[];

    for (final item in MockData.documentListing.where((i) => !i.isFolder)) {
      // 🔍 filtro de búsqueda (mock)
      if (normalizedQuery.isNotEmpty &&
          !item.name.toLowerCase().contains(normalizedQuery)) {
        continue;
      }

      // 🔴 Snapshot REAL (obligatorio por el modelo)
      final snap =
          await firestore.collection('documents').doc(item.id).get();

      if (!snap.exists) continue;

      results.add(
        SearchResultItem(
          id: item.id,
          title: item.name,
          location: item.path.isNotEmpty
              ? 'En ${item.path}'
              : 'Documentación',
          snapshot: snap,
        ),
      );
    }

    return results;
  }
}
