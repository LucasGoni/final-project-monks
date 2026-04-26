/// Representa un comentario dentro de una revisión.
class ReviewComment {
  const ReviewComment({
    required this.id,
    required this.author,
    required this.message,
    this.initials = '',
  });

  final String id;
  final String author;
  final String message;
  final String initials;
}
