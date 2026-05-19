import 'package:monk_doc/shared/models/review_comment.dart';

class ReviewRequest {
  const ReviewRequest({
    required this.id,
    required this.documentId,
    required this.documentName,
    required this.requestedBy,
    required this.timeLabel,
    required this.status,
    this.comments = const <ReviewComment>[],
  });

  final String id;
  final String documentId;
  final String documentName;
  final String requestedBy;
  final String timeLabel;
  final String status;
  final List<ReviewComment> comments;

  ReviewRequest copyWith({
    String? id,
    String? documentId,
    String? documentName,
    String? requestedBy,
    String? timeLabel,
    String? status,
    List<ReviewComment>? comments,
  }) {
    return ReviewRequest(
      id: id ?? this.id,
      documentId: documentId ?? this.documentId,
      documentName: documentName ?? this.documentName,
      requestedBy: requestedBy ?? this.requestedBy,
      timeLabel: timeLabel ?? this.timeLabel,
      status: status ?? this.status,
      comments: comments ?? this.comments,
    );
  }
}