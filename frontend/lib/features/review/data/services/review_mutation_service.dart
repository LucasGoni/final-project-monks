import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monk_doc/shared/errors/review_already_pending_exception.dart';
import 'package:monk_doc/shared/providers/firebase_client_providers.dart';

class ReviewMutationService {
  ReviewMutationService(this._functions);

  final FirebaseFunctions _functions;

  Future<void> sendDocumentToReview(String documentId) async {
    await _functions.httpsCallable('sendDocumentToReview').call({
      'documentId': documentId,
    });
  }

  Future<void> approveReview(String reviewId) async {
    final callable = _functions.httpsCallable('approveReviewRequest');
    try {
      await callable.call(<String, dynamic>{'reviewId': reviewId});
    } on FirebaseFunctionsException catch (error) {
      _rethrowAsDomainError(error);
    }
  }

  Future<void> rejectReview(String reviewId) async {
    final callable = _functions.httpsCallable('rejectReviewRequest');
    try {
      await callable.call(<String, dynamic>{'reviewId': reviewId});
    } on FirebaseFunctionsException catch (error) {
      _rethrowAsDomainError(error);
    }
  }

  Never _rethrowAsDomainError(FirebaseFunctionsException error) {
    if (error.code == 'failed-precondition') {
      throw const ReviewAlreadyPendingException();
    }
    if (error.code == 'permission-denied') {
      throw Exception('No tenés permisos para esta acción.');
    }
    if (error.code == 'not-found') {
      throw Exception('La review o el documento ya no existen.');
    }
    throw Exception(error.message ?? 'No pudimos completar la acción.');
  }
}

final reviewMutationServiceProvider = Provider<ReviewMutationService>((ref) {
  return ReviewMutationService(ref.read(firebaseFunctionsProvider));
});
