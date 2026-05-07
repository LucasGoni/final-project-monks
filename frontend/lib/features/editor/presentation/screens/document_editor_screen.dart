
import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monk_doc/core/widgets/app_buttons.dart';
import 'package:monk_doc/core/widgets/app_feedback.dart';
import 'package:monk_doc/core/widgets/async_state_widgets.dart';
import 'package:monk_doc/core/widgets/breadcrumbs.dart';
import 'package:monk_doc/core/widgets/page_container.dart';
import 'package:monk_doc/shared/enums/ui_state_variant.dart';
import 'package:monk_doc/shared/models/document_detail.dart';
import 'package:monk_doc/shared/providers/app_providers.dart';

/// ---------------------------------------------------------------------------
/// Presenta el editor Markdown con preview integrada.
///
/// Importante:
/// - El breadcrumb NO viene del modelo
/// - Se deriva desde category + title
/// - editableDocumentProvider es la fuente de verdad
/// ---------------------------------------------------------------------------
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
        error: (_, __) => const ErrorStateView(
          message: 'No pudimos abrir el editor.',
        ),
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
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.document.markdownContent,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool get _hasChanges =>
      _controller.text != widget.document.markdownContent;

  bool get _hasValidContent => _controller.text.trim().isNotEmpty;

  Future<void> _saveChanges() async {
    if (!_hasValidContent) {
      showAppSnackBar(context, 'El contenido no puede estar vacío.');
      return;
    }
    if (!_hasChanges) {
      showAppSnackBar(context, 'No hay cambios para guardar.');
      return;
    }

    setState(() => _isSaving = true);

    try {
      await ProviderScope.containerOf(context, listen: false)
          .read(appSessionProvider.notifier)
          .saveDocument(
            documentId: widget.document.id,
            markdown: _controller.text,
          );
      if (!mounted) return;
      showAppSnackBar(context, 'Cambios guardados.');
    } catch (_) {
      if (!mounted) return;
      showAppSnackBar(context, 'No pudimos guardar los cambios.');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          /// ---------------------------------------------------------------
          /// Breadcrumb DERIVADO (no almacenado en el modelo)
          /// ---------------------------------------------------------------
          Breadcrumbs(
            text:
                'Documentación › ${widget.document.category} › ${widget.document.title}',
          ),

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
                  label: _isSaving ? 'Guardando...' : 'Guardar',
                  onPressed: (!_hasChanges || !_hasValidContent || _isSaving)
                      ? null
                      : _saveChanges,
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          Expanded(
            child: TabBarView(
              children: <Widget>[
                /// ---------------------------
                /// Editor
                /// ---------------------------
                Container(
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: Theme.of(context).dividerColor,
                    ),
                  ),
                  padding: const EdgeInsets.all(20),
                  child: TextField(
                    maxLines: null,
                    expands: true,
                    decoration:
                        const InputDecoration.collapsed(hintText: ''),
                    controller: _controller,
                    onChanged: (_) => setState(() {}),
                  ),
                ),

                /// ---------------------------
                /// Vista previa Markdown
                /// ---------------------------
                Container(
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: Theme.of(context).dividerColor,
                    ),
                  ),
                  padding: const EdgeInsets.all(20),
                  child: Markdown(data: _controller.text),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
