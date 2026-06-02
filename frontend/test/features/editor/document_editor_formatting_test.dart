import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:monk_doc/features/editor/presentation/screens/document_editor_screen.dart';
import 'package:monk_doc/shared/models/document_detail.dart';
import 'package:monk_doc/shared/models/document_node.dart';
import 'package:monk_doc/shared/providers/app_providers.dart';
import 'package:monk_doc/shared/providers/firestore_provider.dart';

// ---------------------------------------------------------------------------
// Stub session controller — no Firebase, no-ops all async methods.
// ---------------------------------------------------------------------------

class _StubSessionController extends AppSessionController {
  @override
  AppSessionState build() {
    return AppSessionState.initial(isAuthenticated: true);
  }

  @override
  Future<void> bootstrapSession() async {}

  @override
  Future<void> lockDocument({required String documentId}) async {}

  @override
  Future<void> unlockDocument({required String documentId}) async {}

  @override
  Future<void> saveDocumentAndUnlock({
    required String documentId,
    required String markdown,
    String? category,
    String? parentId,
  }) async {}

  @override
  Future<void> logout() async {
    state = AppSessionState.initial(isAuthenticated: false);
  }
}

// ---------------------------------------------------------------------------
// Shared test fixtures
// ---------------------------------------------------------------------------

const _kDocId = 'test-editor-doc';

DocumentDetail _makeDoc({
  String markdownContent = 'Initial content',
  String category = 'Guías',
  String parentId = '',
}) {
  final now = Timestamp.fromDate(DateTime(2025, 1, 1));
  return DocumentDetail(
    id: _kDocId,
    title: 'Test Editor Doc',
    category: category,
    parentId: parentId,
    markdownContent: markdownContent,
    versionLabel: 'v1.0',
    createdAt: now,
    createdBy: 'Tester',
    updatedAt: now,
    updatedBy: 'Tester',
    status: 'Borrador',
    ownerId: 'user-1',
    ownerName: 'Tester',
    // isLocked = false (default) → editor opens normally
  );
}

// ---------------------------------------------------------------------------
// Helper: pumps the DocumentEditorScreen with mocked providers.
// ---------------------------------------------------------------------------

Future<void> _pumpEditor(
  WidgetTester tester,
  DocumentDetail document, {
  List<DocumentNode> folders = const [],
}) async {
  tester.view.physicalSize = const Size(1600, 1200);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  // GoRouter is required because the editor uses context.go('/documents') on save
  // and context.pop() on lock conflict.
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => Scaffold(
          body: DocumentEditorScreen(documentId: _kDocId),
        ),
      ),
      GoRoute(
        path: '/documents',
        builder: (context, state) =>
            const Scaffold(body: Text('Documents screen')),
      ),
    ],
  );

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appSessionProvider.overrideWith(_StubSessionController.new),
        firestoreDocumentDetailProvider(_kDocId).overrideWith(
          (ref) => Future.value(document),
        ),
        firestoreFoldersProvider.overrideWith(
          (ref) => Stream.value(folders),
        ),
      ],
      child: MaterialApp.router(routerConfig: router),
    ),
  );

  // Wait for FutureProvider to resolve and tabs to render.
  await tester.pumpAndSettle();
}

// ---------------------------------------------------------------------------
// Tests
// ---------------------------------------------------------------------------

void main() {
  // =========================================================================
  // Group 1: Formatting toolbar buttons
  // =========================================================================

  group('DocumentEditorScreen — formatting toolbar', () {
    testWidgets(
      'Negrita button wraps placeholder when no text is selected',
      (WidgetTester tester) async {
        await _pumpEditor(tester, _makeDoc(markdownContent: ''));

        // Verify the editor tab is visible
        expect(find.text('Negrita'), findsOneWidget);

        await tester.tap(find.text('Negrita'));
        await tester.pump();

        final textField = find.byType(TextField);
        expect(textField, findsOneWidget);

        final controller = tester.widget<TextField>(textField).controller!;
        expect(controller.text, '**texto en negrita**');
      },
    );

    testWidgets(
      'Cursiva button wraps placeholder when no text is selected',
      (WidgetTester tester) async {
        await _pumpEditor(tester, _makeDoc(markdownContent: ''));

        await tester.tap(find.text('Cursiva'));
        await tester.pump();

        final controller =
            tester.widget<TextField>(find.byType(TextField)).controller!;
        expect(controller.text, '*texto en cursiva*');
      },
    );

    testWidgets(
      'Código button wraps placeholder when no text is selected',
      (WidgetTester tester) async {
        await _pumpEditor(tester, _makeDoc(markdownContent: ''));

        await tester.tap(find.text('Código'));
        await tester.pump();

        final controller =
            tester.widget<TextField>(find.byType(TextField)).controller!;
        expect(controller.text, '`código`');
      },
    );

    testWidgets(
      'Título button prepends heading marker when no text is selected',
      (WidgetTester tester) async {
        await _pumpEditor(tester, _makeDoc(markdownContent: ''));

        await tester.tap(find.text('Título'));
        await tester.pump();

        final controller =
            tester.widget<TextField>(find.byType(TextField)).controller!;
        expect(controller.text, '# Título');
      },
    );

    testWidgets(
      'Lista button prepends list marker when no text is selected',
      (WidgetTester tester) async {
        await _pumpEditor(tester, _makeDoc(markdownContent: ''));

        await tester.tap(find.text('Lista'));
        await tester.pump();

        final controller =
            tester.widget<TextField>(find.byType(TextField)).controller!;
        expect(controller.text, '- Item de lista');
      },
    );

    testWidgets(
      'all six format buttons are visible in the editor tab',
      (WidgetTester tester) async {
        await _pumpEditor(tester, _makeDoc());

        expect(find.text('Negrita'), findsOneWidget);
        expect(find.text('Cursiva'), findsOneWidget);
        expect(find.text('Título'), findsOneWidget);
        expect(find.text('Lista'), findsOneWidget);
        expect(find.text('Código'), findsOneWidget);
        expect(find.text('Texto normal'), findsOneWidget);
      },
    );

    testWidgets(
      'Negrita button appends to existing content when field has text',
      (WidgetTester tester) async {
        await _pumpEditor(tester, _makeDoc(markdownContent: 'Inicio '));

        await tester.tap(find.text('Negrita'));
        await tester.pump();

        final controller =
            tester.widget<TextField>(find.byType(TextField)).controller!;
        // When the cursor is at end and no selection, it wraps the placeholder
        // appended at cursor position (end of text).
        expect(controller.text, contains('**texto en negrita**'));
      },
    );
  });

  // =========================================================================
  // Group 2: Category selector
  // =========================================================================

  group('DocumentEditorScreen — category selector', () {
    testWidgets(
      'category selector is hidden initially',
      (WidgetTester tester) async {
        await _pumpEditor(
          tester,
          _makeDoc(),
          folders: [
            const DocumentNode(
              id: 'f1',
              name: 'Engineering',
              isFolder: true,
              path: 'Engineering',
            ),
          ],
        );

        // The Categoría label should NOT be visible before expanding
        expect(find.text('Categoría'), findsNothing);
      },
    );

    testWidgets(
      'tapping Mostrar información reveals the category dropdown',
      (WidgetTester tester) async {
        await _pumpEditor(
          tester,
          _makeDoc(),
          folders: [
            const DocumentNode(
              id: 'f1',
              name: 'Engineering',
              isFolder: true,
              path: 'Engineering',
            ),
          ],
        );

        // Expand the info section
        await tester.tap(find.text('Mostrar información'));
        await tester.pumpAndSettle();

        // The dropdown label 'Categoría' should now be visible
        expect(find.text('Categoría'), findsOneWidget);
      },
    );

    testWidgets(
      'category dropdown shows folder options from firestoreFoldersProvider',
      (WidgetTester tester) async {
        await _pumpEditor(
          tester,
          _makeDoc(),
          folders: [
            const DocumentNode(
              id: 'f1',
              name: 'Engineering',
              isFolder: true,
              path: 'Engineering',
            ),
          ],
        );

        // Expand info section
        await tester.tap(find.text('Mostrar información'));
        await tester.pumpAndSettle();

        // Open the dropdown
        await tester.tap(find.byType(DropdownButtonFormField<String>));
        await tester.pumpAndSettle();

        // 'Engineering' folder option should appear
        expect(find.text('Engineering'), findsWidgets);
      },
    );

    testWidgets(
      'category dropdown shows multiple folder options',
      (WidgetTester tester) async {
        await _pumpEditor(
          tester,
          _makeDoc(),
          folders: [
            const DocumentNode(
              id: 'f1',
              name: 'Engineering',
              isFolder: true,
              path: 'Engineering',
            ),
            const DocumentNode(
              id: 'f2',
              name: 'Marketing',
              isFolder: true,
              path: 'Marketing',
            ),
          ],
        );

        await tester.tap(find.text('Mostrar información'));
        await tester.pumpAndSettle();

        await tester.tap(find.byType(DropdownButtonFormField<String>));
        await tester.pumpAndSettle();

        expect(find.text('Engineering'), findsWidgets);
        expect(find.text('Marketing'), findsWidgets);
      },
    );
  });
}
