import 'package:monk_doc/shared/models/review_request.dart';

/// Define el contrato del módulo de revisiones.
abstract class ReviewRepository {
  Future<List<ReviewRequest>> getPending();

  Future<List<ReviewRequest>> getSubmitted();

  Future<List<ReviewRequest>> getCompleted();

  Future<ReviewRequest> getReviewById(String reviewId);
}
