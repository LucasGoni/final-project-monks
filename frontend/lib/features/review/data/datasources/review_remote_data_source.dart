import 'package:monk_doc/shared/models/review_request.dart';

/// Define la interfaz futura para revisiones remotas.
abstract class ReviewRemoteDataSource {
  Future<List<ReviewRequest>> getPending();

  Future<List<ReviewRequest>> getSubmitted();

  Future<List<ReviewRequest>> getCompleted();

  Future<ReviewRequest> getReviewById(String reviewId);
}
