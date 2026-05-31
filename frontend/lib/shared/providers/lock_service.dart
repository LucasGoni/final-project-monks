import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:monk_doc/shared/providers/firebase_providers.dart';

/// =====================================================
/// Provider de servicio de bloqueo de documentos
/// =====================================================
/// Expone la lógica necesaria para liberar candados expirados
/// sobre documentos almacenados en Firestore.
final lockServiceProvider = Provider<LockService>((ref) {
  final firestore = ref.read(firebaseFirestoreProvider);
  return LockService(firestore);
});

/// =====================================================
/// Servicio LockService
/// =====================================================
class LockService {
  LockService(this.firestore);

  final FirebaseFirestore firestore;

  /// Libera el lock del documento si el bloqueo ha expirado.
  Future<void> releaseLockIfExpired(dynamic doc) async {
    final bool isExpired = doc.isLockExpired;
    if (!isExpired) return;

    await firestore.collection('documents').doc(doc.id).update({
      'isLocked': false,
      'lockedByUserId': null,
      'lockedByFullName': null,
      'lockedAt': null,
    });
  }
}
