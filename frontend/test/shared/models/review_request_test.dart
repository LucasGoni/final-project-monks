import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monk_doc/shared/models/review_request.dart';

ReviewRequest _review({
  required String id,
  required String status,
  String documentId = 'doc-1',
  DateTime? createdAt,
  DateTime? decidedAt,
}) {
  return ReviewRequest(
    id: id,
    documentId: documentId,
    documentName: 'Doc',
    requestedById: 'owner-1',
    requestedBy: 'Owner',
    timeLabel: 'Hace un momento',
    status: status,
    createdAt: createdAt == null
        ? null
        : Timestamp.fromDate(createdAt),
    decidedAt: decidedAt == null
        ? null
        : Timestamp.fromDate(decidedAt),
  );
}

void main() {
  test('keeps rejected review visible when there is no later approval', () {
    final rejected = _review(
      id: 'r1',
      status: 'Rechazada',
      decidedAt: DateTime(2026, 6, 8, 10),
    );

    expect(isActiveRejectedReview(rejected, [rejected]), isTrue);
  });

  test('hides rejected review when a later approval exists for same document', () {
    final rejected = _review(
      id: 'r1',
      status: 'Rechazada',
      decidedAt: DateTime(2026, 6, 8, 10),
    );
    final approved = _review(
      id: 'r2',
      status: 'Aprobada',
      decidedAt: DateTime(2026, 6, 8, 12),
    );

    expect(isActiveRejectedReview(rejected, [rejected, approved]), isFalse);
  });

  test('keeps newer rejection visible after an older approval', () {
    final approved = _review(
      id: 'r1',
      status: 'Aprobada',
      decidedAt: DateTime(2026, 6, 8, 10),
    );
    final rejected = _review(
      id: 'r2',
      status: 'Rechazada',
      decidedAt: DateTime(2026, 6, 8, 14),
    );

    expect(isActiveRejectedReview(rejected, [approved, rejected]), isTrue);
  });
}
