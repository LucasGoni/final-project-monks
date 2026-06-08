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
      final details = error.details;
      if (details is Map && details['code'] == 'stale-base-version') {
        throw Exception(
          error.message ??
              'Esta versión fue creada sobre una publicación anterior.',
        );
      }
      final message = error.message ?? '';
      if (message.toLowerCase().contains('revisión pendiente') ||
          message.toLowerCase().contains('revision pendiente')) {
        throw const ReviewAlreadyPendingException();
      }
      throw Exception(
        error.message ?? 'No pudimos completar la acción solicitada.',
      );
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
