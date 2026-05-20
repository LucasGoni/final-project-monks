import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:monk_doc/features/search/data/datasources/search_remote_data_source.dart';
import 'package:monk_doc/shared/mocks/mock_data.dart';
import 'package:monk_doc/shared/models/search_result_item.dart';
import 'package:monk_doc/shared/models/document_node.dart';
import 'package:monk_doc/core/utils/date_utils.dart';

class SearchMockDataSource implements SearchRemoteDataSource {
  final FirebaseFirestore firestore;

  SearchMockDataSource(this.firestore);

  @override
  Future<List<SearchResultItem>> searchDocuments(String query) async {
    final normalizedQuery = query.trim().toLowerCase();
    final results = <SearchResultItem>[];

    /// ✅ cache para evitar múltiples llamadas a users
    final Map<String, String> userCache = {};

    for (final item in MockData.documentListing.where((i) => !i.isFolder)) {
      // 🔍 filtro búsqueda
      if (normalizedQuery.isNotEmpty &&
          !item.name.toLowerCase().contains(normalizedQuery)) {
        continue;
      }

      final snap =
          await firestore.collection('documents').doc(item.id).get();

      if (!snap.exists) continue;

      final data = snap.data() as Map<String, dynamic>;

      // ✅ ===============================
      // 🔹 usuario que actualizó
      // ✅ ===============================
      final String? updatedByUid = data['updatedByUid'];
      String updatedByName = '';

      if (updatedByUid != null && updatedByUid.isNotEmpty) {
        if (userCache.containsKey(updatedByUid)) {
          updatedByName = userCache[updatedByUid]!;
        } else {
          final userSnap = await firestore
              .collection('users')
              .doc(updatedByUid)
              .get();

          if (userSnap.exists) {
            updatedByName =
                userSnap.data()?['fullName'] as String? ?? '';
            userCache[updatedByUid] = updatedByName;
          }
        }
      }

      // ✅ ===============================
      // 🔹 fecha formateada
      // ✅ ===============================
      final timestamp = data['updatedAt'] as Timestamp?;
      final formattedDate = formatTimestamp(timestamp);

      final updatedLabel = updatedByName.isNotEmpty
          ? 'Actualizado el $formattedDate - por $updatedByName'
          : 'Actualizado el $formattedDate';

      // ✅ ===============================
      // 🔒 DATOS RAW (sin lógica)
      // ✅ ===============================
      final lockedAt =
          (data['lockedAt'] as Timestamp?)?.toDate();

      // ✅ ===============================
      // 📦 DocumentNode (source of truth)
      // ✅ ===============================
      final documentNode = DocumentNode(
        id: item.id,
        name: item.name,
        path: item.path.isNotEmpty
            ? 'En ${item.path}'
            : 'Documentación',
        isFolder: false,

        updatedAt: updatedLabel,
        updatedAtRaw: data['updatedAt'] as Timestamp?,

        // 🔒 raw
        isLocked: data['isLocked'] ?? false,
        lockedAt: lockedAt,
        lockedByUserId: data['lockedByUserId'],
        lockedByFullName: data['lockedByFullName'],
      );

      // ✅ ===============================
      // 🔎 resultado final
      // ✅ ===============================
      results.add(
        SearchResultItem(
          doc: documentNode,
        ),
      );
    }

    return results;
  }
}
