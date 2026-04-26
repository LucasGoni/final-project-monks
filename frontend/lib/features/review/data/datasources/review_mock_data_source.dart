import 'package:monk_doc/features/review/data/datasources/review_remote_data_source.dart';
import 'package:monk_doc/shared/mocks/mock_data.dart';
import 'package:monk_doc/shared/models/review_request.dart';

/// Expone solicitudes de revisión mock.
class ReviewMockDataSource implements ReviewRemoteDataSource {
  @override
  Future<List<ReviewRequest>> getCompleted() async =>
      MockData.completedReviewRequests;

  @override
  Future<List<ReviewRequest>> getPending() async =>
      MockData.pendingReviewRequests;

  @override
  Future<ReviewRequest> getReviewById(String reviewId) async =>
      MockData.pendingReviewRequests.first;

  @override
  Future<List<ReviewRequest>> getSubmitted() async =>
      MockData.submittedReviewRequests;
}
