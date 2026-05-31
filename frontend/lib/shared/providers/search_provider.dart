
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monk_doc/shared/models/document_node.dart';
import 'package:monk_doc/shared/models/search_result_item.dart';
import 'package:monk_doc/shared/providers/firebase_providers.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:monk_doc/shared/utils/timestamp_utils.dart';
/// =====================================================
/// Firestore providers: búsqueda
/// =====================================================
/// Búsqueda en texto completo básico sobre títulos de documentos
final firestoreSearchProvider =
    FutureProvider.family<List<SearchResultItem>, String>((ref, query) async {
  final firestore = ref.read(firebaseFirestoreProvider);

  final normalizedQuery = query.trim().toLowerCase();
  if (normalizedQuery.isEmpty) {
    return [];
  }

  final snap = await firestore
      .collection('documents')
      .where('isDeleted', isEqualTo: false)
      .get();

  final Map<String, String> userCache = {};

  return Future.wait(
    snap.docs.where((doc) {
      final title = (doc.data()['title'] ?? '').toString().toLowerCase();
      return title.contains(normalizedQuery);
    }).map((doc) async {
      final data = doc.data();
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
            updatedByName = userSnap.data()?['fullName'] as String? ?? '';
            userCache[updatedByUid] = updatedByName;
          }
        }
      }

      final timestamp = data['updatedAt'] as Timestamp?;
      final formattedDate = formatTimestamp(timestamp);

      final updatedLabel = updatedByName.isNotEmpty
          ? 'Actualizado el $formattedDate - por $updatedByName'
          : 'Actualizado el $formattedDate';

      final lockedAt = (data['lockedAt'] as Timestamp?)?.toDate();

      final documentNode = DocumentNode(
        id: doc.id,
        name: data['title'] ?? 'Sin título',
        path: data['category'] != null
            ? 'En ${data['category']}'
            : 'Documentación',
        isFolder: false,
        updatedAt: updatedLabel,
        updatedAtRaw: data['updatedAt'] as Timestamp?,
        isLocked: data['isLocked'] ?? false,
        lockedAt: lockedAt,
        lockedByUserId: data['lockedByUserId'] as String?,
        lockedByFullName: data['lockedByFullName'] as String?,
      );

      return SearchResultItem(doc: documentNode);
    }),
  );
});
