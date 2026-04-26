import 'package:monk_doc/shared/models/review_comment.dart';

/// Modela una solicitud de revisión del flujo editorial.
class ReviewRequest {
  const ReviewRequest({
    required this.id,
    required this.documentName,
    required this.requestedBy,
    required this.timeLabel,
    required this.status,
    this.comments = const <ReviewComment>[],
  });

  final String id;
  final String documentName;
  final String requestedBy;
  final String timeLabel;
  final String status;
  final List<ReviewComment> comments;

  /// Crea una copia parcial de una solicitud de revisión.
  ReviewRequest copyWith({
    String? id,
    String? documentName,
    String? requestedBy,
    String? timeLabel,
    String? status,
    List<ReviewComment>? comments,
  }) {
    return ReviewRequest(
      id: id ?? this.id,
      documentName: documentName ?? this.documentName,
      requestedBy: requestedBy ?? this.requestedBy,
      timeLabel: timeLabel ?? this.timeLabel,
      status: status ?? this.status,
      comments: comments ?? this.comments,
    );
  }
}
