import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monk_doc/shared/domain/document_access_policy.dart';
import 'package:monk_doc/shared/models/app_user.dart';
import 'package:monk_doc/shared/models/document_detail.dart';
import 'package:monk_doc/shared/models/user_role.dart';

AppUser _user({
  required String id,
  required String role,
}) {
  return AppUser(
    id: id,
    email: '$id@example.com',
    fullName: 'Test User',
    initials: 'TU',
    role: role,
    memberSince: '2025',
  );
}

DocumentDetail _document({
  String ownerId = 'owner-1',
  String? lockedByUserId,
  String? lockedByFullName,
  bool isLocked = false,
  DateTime? lockedAt,
}) {
  final now = Timestamp.fromDate(DateTime(2025, 1, 1));

  return DocumentDetail(
    id: 'doc-1',
    title: 'Doc',
    category: 'Docs',
    parentId: '',
    markdownContent: '# Doc',
    versionLabel: 'v1.0',
    createdAt: now,
    createdBy: 'Tester',
    updatedAt: now,
    updatedBy: 'Tester',
    ownerId: ownerId,
    ownerName: 'Owner',
    isLocked: isLocked,
    lockedByUserId: lockedByUserId,
    lockedByFullName: lockedByFullName,
    lockedAt: lockedAt == null ? null : Timestamp.fromDate(lockedAt),
  );
}

void main() {
  const policy = DocumentAccessPolicy();

  test('allows owners to edit unlocked docs', () {
    final user = _user(id: 'owner-1', role: UserRole.editor.value);
    expect(policy.canEditNow(_document(ownerId: 'owner-1'), user), isTrue);
  });

  test('blocks editing when another user holds a valid lock', () {
    final user = _user(id: 'user-2', role: UserRole.editor.value);
    final lockedDocument = _document(
      isLocked: true,
      lockedByUserId: 'user-1',
      lockedByFullName: 'Other User',
      lockedAt: DateTime.now(),
    );

    expect(policy.canEditNow(lockedDocument, user), isFalse);
    expect(policy.isLockedByOther(lockedDocument, user), isTrue);
  });

  test('allows admins to unlock documents', () {
    final admin = _user(id: 'admin-1', role: UserRole.admin.value);
    final lockedDocument = _document(
      isLocked: true,
      lockedByUserId: 'user-1',
      lockedAt: DateTime.now(),
    );

    expect(policy.canUnlockDocument(lockedDocument, admin), isTrue);
  });

  test('allows editors to submit reviews for owned documents', () {
    final editor = _user(id: 'owner-1', role: UserRole.editor.value);
    expect(policy.canSubmitReview(_document(ownerId: 'owner-1'), editor), isTrue);
  });

  test('allows lectores to edit and submit their own documents', () {
    final lector = _user(id: 'owner-1', role: UserRole.lector.value);
    final document = _document(ownerId: 'owner-1');

    expect(policy.canEditNow(document, lector), isTrue);
    expect(policy.canSubmitReview(document, lector), isTrue);
  });
}
