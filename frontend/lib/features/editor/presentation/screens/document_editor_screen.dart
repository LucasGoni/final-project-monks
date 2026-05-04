import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monk_doc/core/widgets/app_buttons.dart';
import 'package:monk_doc/core/widgets/app_feedback.dart';
import 'package:monk_doc/core/widgets/async_state_widgets.dart';
import 'package:monk_doc/core/widgets/breadcrumbs.dart';
import 'package:monk_doc/core/widgets/page_container.dart';
import 'package:monk_doc/features/documents/presentation/widgets/document_markdown_card.dart';
import 'package:monk_doc/features/documents/presentation/widgets/document_metadata_card.dart';
import 'package:monk_doc/shared/enums/ui_state_variant.dart';
import 'package:monk_doc/shared/models/document_detail.dart';
import 'package:monk_doc/shared/providers/app_providers.dart';

/// Presenta el editor markdown con preview integrada.
class DocumentEditorScreen extends ConsumerWidget {
  const DocumentEditorScreen({
    required this.documentId,
    required this.variant,
    super.key,
  });

  final String documentId;
  final UiStateVariant variant;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final document = ref.watch(
      editableDocumentProvider((id: documentId, variant: variant)),
    );

    return PageContainer(
      child: document.when(
        data: (item) => _EditorTabs(document: item),
        error: (error, stackTrace) =>
            const ErrorStateView(message: 'No pudimos abrir el editor.'),
        loading: () => const LoadingStateView(),
      ),
    );
  }
}

class _EditorTabs extends StatefulWidget {
  const _EditorTabs({required this.document});

  final DocumentDetail document;

  @override
  State<_EditorTabs> createState() => _EditorTabsState();
}

class _EditorTabsState extends State<_EditorTabs> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.document.markdownContent);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Breadcrumbs(
            text: '${widget.document.breadcrumb} > ${widget.document.title}',
          ),
          const SizedBox(height: 18),
          DocumentMetadataCard(document: widget.document),
          const SizedBox(height: 18),
          Row(
            children: <Widget>[
              const Expanded(
                child: TabBar(
                  isScrollable: true,
                  dividerColor: Colors.transparent,
                  tabAlignment: TabAlignment.start,
                  tabs: <Widget>[
                    Tab(text: 'Editar'),
                    Tab(text: 'Vista previa'),
                  ],
                ),
              ),
              SizedBox(
                width: 140,
                child: AppPrimaryButton(
                  label: 'Guardar',
                  onPressed: () async {
                    await ProviderScope.containerOf(context, listen: false)
                        .read(appSessionProvider.notifier)
                        .saveDocument(
                          documentId: widget.document.id,
                          markdown: _controller.text,
                        );
                    if (!context.mounted) {
                      return;
                    }
                    showAppSnackBar(context, 'Cambios guardados.');
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Expanded(
            child: TabBarView(
              children: <Widget>[
                Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: Theme.of(context).dividerColor),
                  ),
                  padding: const EdgeInsets.all(20),
                  child: TextField(
                    maxLines: null,
                    expands: true,
                    decoration: const InputDecoration.collapsed(hintText: ''),
                    controller: _controller,
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                DocumentMarkdownCard(
                  markdown: _controller.text,
                  scrollable: true,
                  emptyMessage:
                      'La vista previa aparecera cuando escribas contenido Markdown.',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
