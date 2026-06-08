import 'package:monk_doc/shared/models/review_comment.dart';

class ReviewRequest {
  const ReviewRequest({
    required this.id,
    required this.documentId,
    required this.documentName,
    required this.requestedById,
    required this.requestedBy,
    required this.timeLabel,
    required this.status,
    this.reviewedVersionId,
    this.comments = const <ReviewComment>[],
  });

  final String id;
  final String documentId;
  final String documentName;
  final String requestedById;
  final String requestedBy;
  final String timeLabel;
  final String status;
  final String? reviewedVersionId;
  final List<ReviewComment> comments;

  ReviewRequest copyWith({
    String? id,
    String? documentId,
    String? documentName,
    String? requestedById,
    String? requestedBy,
    String? timeLabel,
    String? status,
    String? reviewedVersionId,
    List<ReviewComment>? comments,
  }) {
    return ReviewRequest(
      id: id ?? this.id,
      documentId: documentId ?? this.documentId,
      documentName: documentName ?? this.documentName,
      requestedById: requestedById ?? this.requestedById,
      requestedBy: requestedBy ?? this.requestedBy,
      timeLabel: timeLabel ?? this.timeLabel,
      status: status ?? this.status,
      reviewedVersionId: reviewedVersionId ?? this.reviewedVersionId,
      comments: comments ?? this.comments,
    );
  }
}
