import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:monk_doc/core/notifications/app_notifications.dart';
import 'package:monk_doc/core/router/app_route_names.dart';
import 'package:monk_doc/features/documents/data/application/documents_controller.dart';
import 'package:monk_doc/features/documents/data/services/documents_mutation_service.dart';

/// ✅ CREATE FOLDER
Future<void> showCreateFolderDialog({
  required BuildContext context,
  required WidgetRef ref,
  required String parentId,
  required bool isShared,
}) {
  final controller = TextEditingController();

  return showDialog<void>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        title: const Text('Nueva carpeta'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: 'Nombre de la carpeta'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () async {
              final name = controller.text.trim();
              if (name.isEmpty) return;

              try {
                await ref
                    .read(documentsControllerProvider)
                    .createFolder(
                      name: name,
                      parentId: parentId,
                      folderScope: isShared ? 'shared' : 'personal',
                    );
              } catch (error) {
                if (!dialogContext.mounted) return;
                showAppError(dialogContext, error);
                return;
              }

              if (dialogContext.mounted) {
                Navigator.pop(dialogContext);
              }
            },
            child: const Text('Crear'),
          ),
        ],
      );
    },
  );
}

/// ✅ CREATE DOCUMENT
Future<void> showCreateDocumentDialog({
  required BuildContext context,
  required WidgetRef ref,
  required String parentId,
  required String category,
}) {
  final controller = TextEditingController();

  return showDialog<void>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        title: const Text('Nuevo documento'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: 'Nombre del documento'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () async {
              final name = controller.text.trim().isEmpty
                  ? 'Nuevo documento'
                  : controller.text.trim();

              try {
                final detail = await ref
                    .read(documentsControllerProvider)
                    .create(name: name, parentId: parentId, category: category);

                if (!context.mounted) return;

                Navigator.pop(dialogContext);

                context.goNamed(
                  AppRouteNames.documentDetail,
                  pathParameters: {'documentId': detail.id},
                  queryParameters: {'edit': 'true'},
                );
              } catch (error) {
                showAppError(dialogContext, error);
              }
            },
            child: const Text('Crear y abrir'),
          ),
        ],
      );
    },
  );
}

/// ✅ UPLOAD MARKDOWN
Future<void> uploadMarkdown({
  required BuildContext context,
  required WidgetRef ref,
  required String parentId,
  required String category,
}) async {
  try {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['md'],
      withData: true,
    );

    if (result == null || result.files.isEmpty) return;

    final file = result.files.first;

    if (file.bytes == null) {
      if (!context.mounted) return;
      showAppErrorMessage(context, 'No pudimos leer el archivo.');
      return;
    }

    final markdown = utf8.decode(file.bytes!);

    final fileName = file.name.endsWith('.md')
        ? file.name.substring(0, file.name.length - 3)
        : file.name;

    final detail = await ref
        .read(documentsMutationServiceProvider)
        .createDocumentFromMarkdownFile(
          name: fileName,
          markdownContent: markdown,
          category: category,
          parentId: parentId,
        );

    if (!context.mounted) return;

    context.goNamed(
      AppRouteNames.documentDetail,
      pathParameters: {'documentId': detail.id},
      queryParameters: {'edit': 'true'},
    );
  } catch (e) {
    if (!context.mounted) return;
    showAppError(context, e);
  }
}
