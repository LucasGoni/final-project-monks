import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:monk_doc/core/router/app_route_names.dart';
import 'package:monk_doc/core/widgets/app_buttons.dart';
import 'package:monk_doc/core/widgets/app_feedback.dart';
import 'package:monk_doc/core/widgets/async_state_widgets.dart';
import 'package:monk_doc/core/widgets/page_container.dart';
import 'package:monk_doc/core/widgets/page_header.dart';
import 'package:monk_doc/features/documents/presentation/widgets/document_list_item.dart';
import 'package:monk_doc/shared/enums/ui_state_variant.dart';
import 'package:monk_doc/shared/models/document_node.dart';
import 'package:monk_doc/shared/providers/app_providers.dart';
import 'dart:convert';
import 'package:file_picker/file_picker.dart';

/// Pantalla principal del explorador documental.
///
/// ✅ SOLO Firestore (sin mocks)
/// ✅ Lista documentos reales
/// ✅ Permite crear documentos y navegar al editor
class DocumentsExplorerScreen extends ConsumerWidget {
  const DocumentsExplorerScreen({required this.variant, super.key});

  final UiStateVariant variant;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // ✅ LISTADO REAL DESDE FIRESTORE
    final listing = ref.watch(firestoreDocumentListingProvider);

    return PageContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          PageHeader(
            title: 'Documentación',
            action: SizedBox(
              width: 260,
              child: Row(
                children: [
                  Expanded(
                    child: AppPrimaryButton(
                      label: '+ Nuevo',
                      onPressed: () => _showCreateDocumentDialog(context, ref),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: AppSecondaryButton(
                      label: 'Subir .md',
                      onPressed: () => _uploadMarkdownFile(context, ref),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          Expanded(child: _buildListing(listing)),
        ],
      ),
    );
  }

  /// Listado principal de documentos (Firestore real)
  Widget _buildListing(AsyncValue<List<DocumentNode>> listing) {
    return listing.when(
      data: (items) => items.isEmpty
          ? const EmptyStateView(
              title: 'Sin documentos',
              message: 'Todavía no hay documentos creados.',
            )
          : ListView.separated(
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (_, index) =>
                  DocumentListItem(document: items[index]),
            ),
      error: (_, __) =>
          const ErrorStateView(message: 'No pudimos cargar los documentos.'),
      loading: () => const LoadingStateView(),
    );
  }

  /// Crear documento (Firestore)
  Future<void> _showCreateDocumentDialog(BuildContext context, WidgetRef ref) {
    final controller = TextEditingController();

    return showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return Dialog(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Nuevo documento',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: controller,
                  decoration: const InputDecoration(
                    hintText: 'Nombre del documento',
                  ),
                ),
                const SizedBox(height: 24),
                AppPrimaryButton(
                  label: 'Crear y abrir',
                  onPressed: () async {
                    final name = controller.text.trim().isEmpty
                        ? 'Nuevo documento'
                        : controller.text.trim();

                    try {
                      final detail = await ref
                          .read(appSessionProvider.notifier)
                          .createDocument(name);

                      if (!dialogContext.mounted) return;

                      Navigator.of(dialogContext).pop();

                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (!context.mounted) return;
                        context.goNamed(
                          AppRouteNames.documentEditor,
                          pathParameters: {'documentId': detail.id},
                        );
                      });
                    } catch (_) {
                      if (!dialogContext.mounted) return;
                      showAppSnackBar(
                        dialogContext,
                        'No pudimos crear el documento.',
                      );
                    }
                  },
                ),
                const SizedBox(height: 12),
                AppSecondaryButton(
                  label: 'Cancelar',
                  onPressed: () => Navigator.of(dialogContext).pop(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _uploadMarkdownFile(BuildContext context, WidgetRef ref) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['md'],
        withData: true,
      );

      if (result == null || result.files.isEmpty) {
        return;
      }

      final file = result.files.first;

      if (file.bytes == null) {
        showAppSnackBar(context, 'No pudimos leer el archivo.');
        return;
      }

      final markdown = utf8.decode(file.bytes!);

      final fileName = file.name.endsWith('.md')
          ? file.name.substring(0, file.name.length - 3)
          : file.name;

      final detail = await ref
          .read(appSessionProvider.notifier)
          .createDocumentFromMarkdownFile(
            name: fileName,
            markdownContent: markdown,
          );

      if (!context.mounted) return;

      context.goNamed(
        AppRouteNames.documentEditor,
        pathParameters: {'documentId': detail.id},
      );
    } catch (e) {
      if (!context.mounted) return;

      showAppSnackBar(context, 'Error al subir archivo Markdown.');
    }
  }
}
