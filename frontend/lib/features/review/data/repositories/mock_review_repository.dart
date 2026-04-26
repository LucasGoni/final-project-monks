import 'package:monk_doc/features/review/data/datasources/review_remote_data_source.dart';
import 'package:monk_doc/features/review/domain/repositories/review_repository.dart';
import 'package:monk_doc/shared/models/review_request.dart';

/// Implementa el repositorio de revisiones contra un datasource abstracto.
class MockReviewRepository implements ReviewRepository {
  const MockReviewRepository(this._dataSource);

  final ReviewRemoteDataSource _dataSource;

  @override
  Future<List<ReviewRequest>> getCompleted() => _dataSource.getCompleted();

  @override
  Future<List<ReviewRequest>> getPending() => _dataSource.getPending();

  @override
  Future<ReviewRequest> getReviewById(String reviewId) =>
      _dataSource.getReviewById(reviewId);

  @override
  Future<List<ReviewRequest>> getSubmitted() => _dataSource.getSubmitted();
}
