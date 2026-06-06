import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monk_doc/shared/models/document_version.dart';
import 'package:monk_doc/shared/providers/app_providers.dart';

DocumentVersion _makeVersion({
  required String id,
  required String label,
  required bool isCurrent,
}) {
  return DocumentVersion(
    id: id,
    versionLabel: label,
    author: 'Tester',
    createdAtLabel: 'Hoy',
    isCurrent: isCurrent,
    versionNumber: int.tryParse(label.replaceAll(RegExp(r'[^0-9]'), '')),
    createdAt: Timestamp.now(),
  );
}

Future<void> _flush() async {
  await Future<void>.delayed(const Duration(milliseconds: 20));
  await Future<void>.delayed(const Duration(milliseconds: 20));
}

void main() {
  test(
    'firestoreDocumentVersionProvider updates isCurrent when history changes',
    () async {
      final documentId = 'doc-1';
      final versionsController =
          StreamController<List<DocumentVersion>>.broadcast();
      final container = ProviderContainer(
        overrides: [
          firestoreDocumentVersionsProvider(
            documentId,
          ).overrideWith((ref) => versionsController.stream),
        ],
      );

      addTearDown(() async {
        await versionsController.close();
        container.dispose();
      });

      DocumentVersion? latest;
      final subscription = container.listen<AsyncValue<DocumentVersion>>(
        firestoreDocumentVersionProvider((
          documentId: documentId,
          versionId: 'ver-9',
        )),
        (previous, next) {
          latest = next.valueOrNull;
        },
        fireImmediately: true,
      );

      addTearDown(subscription.close);

      versionsController.add([
        _makeVersion(id: 'ver-10', label: 'v10.0', isCurrent: true),
        _makeVersion(id: 'ver-9', label: 'v9.0', isCurrent: false),
      ]);
      await _flush();

      expect(latest?.isCurrent, isFalse);

      versionsController.add([
        _makeVersion(id: 'ver-11', label: 'v11.0', isCurrent: true),
        _makeVersion(id: 'ver-10', label: 'v10.0', isCurrent: false),
        _makeVersion(id: 'ver-9', label: 'v9.0', isCurrent: false),
      ]);
      await _flush();

      expect(latest?.isCurrent, isFalse);

      versionsController.add([
        _makeVersion(id: 'ver-11', label: 'v11.0', isCurrent: false),
        _makeVersion(id: 'ver-10', label: 'v10.0', isCurrent: false),
        _makeVersion(id: 'ver-9', label: 'v9.0', isCurrent: true),
      ]);
      await _flush();

      expect(latest?.isCurrent, isTrue);
    },
  );
}
