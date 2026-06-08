import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monk_doc/features/review/presentation/screens/review_detail_screen.dart';
import 'package:monk_doc/shared/enums/ui_state_variant.dart';
import 'package:monk_doc/shared/models/app_user.dart';
import 'package:monk_doc/shared/models/document_detail.dart';
import 'package:monk_doc/shared/models/document_version.dart';
import 'package:monk_doc/shared/models/review_request.dart';
import 'package:monk_doc/shared/providers/app_providers.dart';

class _StubSessionController extends AppSessionController {
  @override
  AppSessionState build() {
    return AppSessionState.initial(isAuthenticated: true).copyWith(
      currentUser: const AppUser(
        id: 'admin-1',
        email: 'admin@monkdoc.com',
        fullName: 'Admin',
        initials: 'AD',
        role: 'admin',
        memberSince: '2025',
      ),
    );
  }

  @override
  Future<void> bootstrapSession() async {}
}

const _reviewId = 'review-1';
const _documentId = 'doc-1';

DocumentDetail _makeDocument({
  required String status,
  required String markdownContent,
  required String publishedMarkdownContent,
  String? publishedVersionId,
}) {
  final now = Timestamp.fromDate(DateTime(2025, 1, 1));

  return DocumentDetail(
    id: _documentId,
    title: 'Documento final',
    category: 'Docs',
    parentId: '',
    markdownContent: markdownContent,
    publishedMarkdownContent: publishedMarkdownContent,
    versionLabel: 'v1.0',
    createdAt: now,
    createdBy: 'Tester',
    updatedAt: now,
    updatedBy: 'Tester',
    status: status,
    ownerId: 'owner-1',
    ownerName: 'Owner',
    publishedVersionId: publishedVersionId,
  );
}

DocumentVersion _makeVersion({
  required String id,
  required String markdownContent,
  bool isCurrent = true,
}) {
  return DocumentVersion(
    id: id,
    versionLabel: 'v1.0',
    author: 'Owner',
    createdAtLabel: 'Hace un momento',
    isCurrent: isCurrent,
    markdownContent: markdownContent,
  );
}

ReviewRequest _makeReview(
  String status, {
  String reviewedVersionId = 'ver-1',
}) {
  return ReviewRequest(
    id: _reviewId,
    documentId: _documentId,
    documentName: 'Documento final',
    requestedById: 'owner-1',
    requestedBy: 'Owner',
    timeLabel: 'Hace un momento',
    status: status,
    reviewedVersionId: reviewedVersionId,
  );
}

Future<void> _pumpScreen(
  WidgetTester tester, {
  required ReviewRequest review,
  required DocumentDetail document,
}) async {
  tester.view.physicalSize = const Size(1600, 1200);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appSessionProvider.overrideWith(_StubSessionController.new),
        firestoreCurrentUserProvider.overrideWith(
          (ref) => Stream.value(const AppUser(
            id: 'admin-1',
            email: 'admin@monkdoc.com',
            fullName: 'Admin',
            initials: 'AD',
            role: 'admin',
            memberSince: '2025',
          )),
        ),
        firestoreReviewsStreamProvider.overrideWith(
          (ref) => Stream.value([review]),
        ),
        firestoreDocumentDetailStreamProvider(_documentId).overrideWith(
          (ref) => Stream.value(document),
        ),
        firestoreDocumentVersionsProvider(_documentId).overrideWith(
          (ref) => Stream.value([
            _makeVersion(
              id: review.reviewedVersionId ?? 'ver-1',
              markdownContent: document.markdownContent,
            ),
          ]),
        ),
      ],
      child: const MaterialApp(
        home: Scaffold(
          body: ReviewDetailScreen(
            reviewId: _reviewId,
            variant: UiStateVariant.success,
          ),
        ),
      ),
    ),
  );

  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  testWidgets(
    'pending first review does not show a version comparison when there is no published version yet',
    (WidgetTester tester) async {
      await _pumpScreen(
        tester,
        review: _makeReview('Pendiente'),
        document: _makeDocument(
          status: 'Borrador',
          markdownContent: 'Contenido enviado a revisión',
          publishedMarkdownContent: '',
          publishedVersionId: null,
        ),
      );

      expect(find.text('Aprobar'), findsOneWidget);
      expect(find.text('Rechazar'), findsOneWidget);
      expect(find.text('Versión base'), findsNothing);
      expect(find.text('Versión anterior'), findsNothing);
    },
  );

  testWidgets(
    'closed reviews hide approval actions and show the final document only',
    (WidgetTester tester) async {
      await _pumpScreen(
        tester,
        review: _makeReview('Aprobada'),
        document: _makeDocument(
          status: 'Publicado',
          markdownContent: 'Contenido borrador',
          publishedMarkdownContent: 'Contenido publicado final',
        ),
      );

      expect(find.text('Aprobar'), findsNothing);
      expect(find.text('Rechazar'), findsNothing);
      expect(find.text('Documento final'), findsOneWidget);
      expect(find.text('Contenido publicado final'), findsOneWidget);
      expect(find.text('Contenido borrador'), findsNothing);
    },
  );

  testWidgets(
    'rejected reviews hide approval actions and show the rejected document',
    (WidgetTester tester) async {
      await _pumpScreen(
        tester,
        review: _makeReview('Rechazada'),
        document: _makeDocument(
          status: 'Rechazado',
          markdownContent: 'Contenido rechazado final',
          publishedMarkdownContent: 'Contenido publicado anterior',
        ),
      );

      expect(find.text('Aprobar'), findsNothing);
      expect(find.text('Rechazar'), findsNothing);
      expect(find.text('Documento final'), findsOneWidget);
      expect(find.text('Rechazado · no publicado'), findsOneWidget);
      expect(find.text('Contenido rechazado final'), findsOneWidget);
      expect(find.text('Contenido publicado anterior'), findsNothing);
    },
  );

  testWidgets(
    'rejected review detail shows rejected status even if document is now published',
    (WidgetTester tester) async {
      await _pumpScreen(
        tester,
        review: _makeReview('Rechazada'),
        document: _makeDocument(
          status: 'Publicado',
          markdownContent: 'Contenido rechazado final',
          publishedMarkdownContent: 'Contenido publicado actual',
        ),
      );

      expect(find.text('Rechazado · no publicado'), findsOneWidget);
      expect(find.text('Publicado'), findsNothing);
      expect(find.text('Contenido rechazado final'), findsOneWidget);
      expect(find.text('Contenido publicado actual'), findsNothing);
    },
  );
}
