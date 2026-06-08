import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monk_doc/features/documents/presentation/screens/document_detail_screen.dart';
import 'package:monk_doc/shared/enums/ui_state_variant.dart';
import 'package:monk_doc/shared/models/app_user.dart';
import 'package:monk_doc/shared/models/document_detail.dart';
import 'package:monk_doc/shared/providers/app_providers.dart';

class _StubSessionController extends AppSessionController {
  @override
  AppSessionState build() {
    return AppSessionState.initial(isAuthenticated: true).copyWith(
      currentUser: const AppUser(
        id: 'owner-1',
        email: 'owner@monkdoc.com',
        fullName: 'Owner',
        initials: 'OW',
        role: 'editor',
        memberSince: '2025',
      ),
    );
  }

  @override
  Future<void> bootstrapSession() async {}
}

const _kDocumentId = 'doc-1';

DocumentDetail _makeDocument() {
  final now = Timestamp.fromDate(DateTime(2025, 1, 1));

  return DocumentDetail(
    id: _kDocumentId,
    title: 'Documento publicado',
    category: 'Docs',
    parentId: '',
    markdownContent: 'Borrador actual',
    publishedMarkdownContent: 'Publicado final',
    versionLabel: 'v2.0',
    createdAt: now,
    createdBy: 'Owner',
    updatedAt: now,
    updatedBy: 'Owner',
    status: 'Publicado',
    ownerId: 'owner-1',
    ownerName: 'Owner',
  );
}

Future<void> _pumpScreen(
  WidgetTester tester, {
  required DocumentOpenContext openedFrom,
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
        firestoreDocumentDetailStreamProvider(_kDocumentId).overrideWith(
          (ref) => Stream.value(_makeDocument()),
        ),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: DocumentDetailScreen(
            documentId: _kDocumentId,
            variant: UiStateVariant.success,
            openedFrom: openedFrom,
          ),
        ),
      ),
    ),
  );

  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  testWidgets(
    'shared view keeps the published snapshot visible',
    (WidgetTester tester) async {
      await _pumpScreen(tester, openedFrom: DocumentOpenContext.shared);

      expect(find.text('Publicado final'), findsOneWidget);
      expect(find.text('Borrador actual'), findsNothing);
      expect(find.text('Publicado'), findsOneWidget);
      expect(
        find.text('Este documento tiene cambios sin publicar. Enviá el documento a revisión para que puedan aprobarlos.'),
        findsNothing,
      );
    },
  );

  testWidgets(
    'default view keeps the editable draft visible',
    (WidgetTester tester) async {
      await _pumpScreen(tester, openedFrom: DocumentOpenContext.mine);

      expect(find.text('Borrador actual'), findsOneWidget);
      expect(find.text('Publicado final'), findsNothing);
      expect(find.text('En edición'), findsOneWidget);
      expect(
        find.text('Este documento tiene cambios sin publicar. Enviá el documento a revisión para que puedan aprobarlos.'),
        findsOneWidget,
      );
    },
  );
}
