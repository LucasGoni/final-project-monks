import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monk_doc/shared/providers/firebase_providers.dart';

class ReviewService {
  final FirebaseFunctions functions;

  ReviewService(this.functions);

  /// 📤 Enviar documento a revisión
  Future<void> sendDocumentToReview(String documentId) async {
    final callable = functions.httpsCallable('sendDocumentToReview');

    await callable.call({
      'documentId': documentId,
    });
  }

  /// ✅ Aprobar revisión
  Future<void> approveReview(String reviewId) async {
    final callable = functions.httpsCallable('approveReviewRequest');

    try {
      await callable.call({
        'reviewId': reviewId,
      });
    } on FirebaseFunctionsException catch (e) {
      throw _mapReviewException(e);
    }
  }

  /// ❌ Rechazar revisión
  Future<void> rejectReview(String reviewId) async {
    final callable = functions.httpsCallable('rejectReviewRequest');

    try {
      await callable.call({
        'reviewId': reviewId,
      });
    } on FirebaseFunctionsException catch (e) {
      throw _mapReviewException(e);
    }
  }

  /// 🧠 Mapeo de errores de Firebase a errores de app
  Exception _mapReviewException(FirebaseFunctionsException e) {
    if (e.code == 'failed-precondition') {
      return Exception('Ya hay una revisión pendiente.');
    }
    if (e.code == 'permission-denied') {
      return Exception('No tenés permisos para esta acción.');
    }
    if (e.code == 'not-found') {
      return Exception('La review o el documento ya no existen.');
    }

    return Exception(e.message ?? 'No pudimos completar la acción.');
  }

  
}

final reviewServiceProvider = Provider<ReviewService>((ref) {
  return ReviewService(
    ref.read(firebaseFunctionsProvider),
  );
});



