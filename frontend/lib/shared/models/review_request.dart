import 'package:cloud_firestore/cloud_firestore.dart';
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
    this.createdAt,
    this.decidedAt,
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
  final Timestamp? createdAt;
  final Timestamp? decidedAt;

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
    Timestamp? createdAt,
    Timestamp? decidedAt,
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
      createdAt: createdAt ?? this.createdAt,
      decidedAt: decidedAt ?? this.decidedAt,
    );
  }
}

/// Rechazo vigente: no fue reemplazado por una aprobación posterior del mismo documento.
bool isActiveRejectedReview(
  ReviewRequest rejected,
  List<ReviewRequest> allReviews,
) {
  if (rejected.status != 'Rechazada') {
    return false;
  }

  final rejectedAt = rejected.decidedAt ?? rejected.createdAt;
  if (rejectedAt == null) {
    return !allReviews.any(
      (review) =>
          review.documentId == rejected.documentId &&
          review.status == 'Aprobada' &&
          review.id != rejected.id,
    );
  }

  return !allReviews.any((review) {
    if (review.documentId != rejected.documentId ||
        review.status != 'Aprobada' ||
        review.id == rejected.id) {
      return false;
    }

    final approvedAt = review.decidedAt ?? review.createdAt;
    if (approvedAt == null) {
      return true;
    }

    return approvedAt.compareTo(rejectedAt) > 0;
  });
}
