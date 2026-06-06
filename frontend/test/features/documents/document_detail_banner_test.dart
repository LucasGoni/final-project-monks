import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monk_doc/shared/enums/ui_state_variant.dart';
import 'package:monk_doc/shared/models/document_detail.dart';
import 'package:monk_doc/shared/providers/app_providers.dart';
import 'package:monk_doc/features/documents/presentation/screens/document_detail_screen.dart';

// ---------------------------------------------------------------------------
// Stub session controller — no Firebase, returns a simple authenticated state.
// ---------------------------------------------------------------------------

class _StubSessionController extends AppSessionController {
  @override
  AppSessionState build() {
    return AppSessionState.initial(isAuthenticated: true);
  }

  @override
  Future<void> bootstrapSession() async {}

  @override
  Future<void> logout() async {
    state = AppSessionState.initial(isAuthenticated: false);
  }
}

// ---------------------------------------------------------------------------
// Helper: builds the minimal DocumentDetail needed by the banner tests.
// ---------------------------------------------------------------------------

DocumentDetail _makeDoc({
  required String markdownContent,
  required String publishedMarkdownContent,
  String status = 'Publicado',
  bool isLocked = false,
  String? lockedByUserId,
  String? lockedByFullName,
}) {
  final now = Timestamp.fromDate(DateTime(2024, 1, 1));
  final lockTimestamp = isLocked ? Timestamp.now() : null;
  return DocumentDetail(
    id: 'test-doc-id',
    title: 'Test Document',
    category: 'Guías',
    parentId: '',
    markdownContent: markdownContent,
    publishedMarkdownContent: publishedMarkdownContent,
    versionLabel: 'v1.0',
    createdAt: now,
    createdBy: 'Tester',
    updatedAt: now,
    updatedBy: 'Tester',
    status: status,
    ownerId: 'user-1',
    ownerName: 'Tester',
    isLocked: isLocked,
    lockedByUserId: lockedByUserId,
    lockedByFullName: lockedByFullName,
    lockedAt: lockTimestamp,
  );
}

// ---------------------------------------------------------------------------
// Helper: pumps a DocumentDetailScreen with the given document overridden.
// ---------------------------------------------------------------------------

Future<void> _pumpScreen(WidgetTester tester, DocumentDetail document) async {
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
        firestoreDocumentDetailStreamProvider(
          'test-doc-id',
        ).overrideWith((ref) => Stream.value(document)),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: DocumentDetailScreen(
            documentId: 'test-doc-id',
            variant: UiStateVariant.success,
          ),
        ),
      ),
    ),
  );

  // Let the stream emit and the widget rebuild.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

// ---------------------------------------------------------------------------
// Tests
// ---------------------------------------------------------------------------

void main() {
  group('DocumentDetailScreen — unpublished-changes banner', () {
    testWidgets(
      'banner shows when markdownContent differs from publishedMarkdownContent',
      (WidgetTester tester) async {
        final doc = _makeDoc(
          markdownContent: 'New content',
          publishedMarkdownContent: 'Old content',
          status: 'Publicado',
        );

        await _pumpScreen(tester, doc);

        expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
        expect(find.textContaining('cambios sin publicar'), findsOneWidget);
      },
    );

    testWidgets('banner message mentions feedback when status is Rechazado', (
      WidgetTester tester,
    ) async {
      final doc = _makeDoc(
        markdownContent: 'New content',
        publishedMarkdownContent: 'Old content',
        status: 'Rechazado',
      );

      await _pumpScreen(tester, doc);

      expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
      expect(find.textContaining('cambios rechazados'), findsOneWidget);
    });

    testWidgets(
      'banner does NOT show when markdownContent matches publishedMarkdownContent',
      (WidgetTester tester) async {
        final doc = _makeDoc(
          markdownContent: 'Same content',
          publishedMarkdownContent: 'Same content',
          status: 'Publicado',
        );

        await _pumpScreen(tester, doc);

        expect(find.byIcon(Icons.warning_amber_rounded), findsNothing);
      },
    );
  });

  group('DocumentDetailScreen — lock banner', () {
    testWidgets(
      'shows a neutral message when the document is locked by the current user',
      (WidgetTester tester) async {
        final doc = _makeDoc(
          markdownContent: 'Same content',
          publishedMarkdownContent: 'Same content',
          isLocked: true,
          lockedByUserId: '',
          lockedByFullName: 'Tester',
        );

        await _pumpScreen(tester, doc);

        expect(find.text('Estás editando este documento.'), findsOneWidget);
        expect(find.textContaining('Documento en edición por'), findsNothing);
      },
    );
  });
}
