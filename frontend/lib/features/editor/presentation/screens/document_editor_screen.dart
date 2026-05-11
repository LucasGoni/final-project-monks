
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:monk_doc/core/widgets/app_buttons.dart';
import 'package:monk_doc/core/widgets/app_feedback.dart';
import 'package:monk_doc/core/widgets/async_state_widgets.dart';
import 'package:monk_doc/core/widgets/breadcrumbs.dart';
import 'package:monk_doc/core/widgets/page_container.dart';

import 'package:monk_doc/features/documents/presentation/widgets/document_markdown_card.dart';
import 'package:monk_doc/features/documents/presentation/widgets/document_metadata_card.dart';

import 'package:monk_doc/shared/models/document_detail.dart';
import 'package:monk_doc/shared/providers/app_providers.dart' as providers;

/// ✅ Editor NO reactivo: snapshot + estado local
class DocumentEditorScreen extends ConsumerStatefulWidget {
  const DocumentEditorScreen({
    required this.documentId,
    super.key,
  });

  final String documentId;

  @override
  ConsumerState<DocumentEditorScreen> createState() =>
      _DocumentEditorScreenState();
}

class _DocumentEditorScreenState
    extends ConsumerState<DocumentEditorScreen> {
  late Future<DocumentDetail> _documentFuture;

  @override
  void initState() {
    super.initState();

    // ✅ Cargar el documento UNA sola vez (NO stream)
    _documentFuture = ref.read(
      providers.firestoreDocumentDetailProvider(widget.documentId).future,
    );
  }

  @override
  Widget build(BuildContext context) {
    return PageContainer(
      child: FutureBuilder<DocumentDetail>(
        future: _documentFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingStateView();
          }

          if (snapshot.hasError || !snapshot.hasData) {
            return const ErrorStateView(
              message: 'No pudimos abrir el editor.',
            );
          }

          return _EditorTabs(document: snapshot.data!);
        },
      ),
    );
  }
}

class _EditorTabs extends StatefulWidget {
  const _EditorTabs({
    required this.document,
  });

  final DocumentDetail document;

  @override
  State<_EditorTabs> createState() => _EditorTabsState();
}


class _EditorTabsState extends State<_EditorTabs> {
  late final FocusScopeNode _focusScope;
  late final TextEditingController _controller;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
  _controller = TextEditingController(
    text: widget.document.markdownContent,
  );

  _controller.addListener(() {
    if (mounted) {
      setState(() {});
    }
  });

  _focusScope = FocusScopeNode();

  // ✅ habilitar foco SOLO después de que la vista es estable
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted) {
      _focusScope.canRequestFocus = true;
    }
  });
}

@override
void dispose() {
  _focusScope.dispose();
  _controller.dispose();
  super.dispose();
}

  bool get _hasChanges =>
      _controller.text != widget.document.markdownContent;

  bool get _hasValidContent =>
      _controller.text.trim().isNotEmpty;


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
        .read(providers.appSessionProvider.notifier)
        .saveDocumentAndUnlock(
          documentId: widget.document.id,
          markdown: _controller.text,
        );

    if (!mounted) return;

    showAppSnackBar(context, 'Cambios guardados.');

    // ✅ NAVEGACIÓN SEGURA (fuera del frame de render)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.go('/documents');
      }
    });

  } catch (_) {
    if (!mounted) return;
    showAppSnackBar(context, 'No pudimos guardar los cambios.');
  } finally {
    if (mounted) {
      setState(() => _isSaving = false);
    }
  }
}


  @override
  Widget build(BuildContext context) {
    
return FocusScope(
  node: _focusScope,
  //canRequestFocus: false, // 🚨 CLAVE para Flutter Web
  child: DefaultTabController(
    length: 2,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Breadcrumbs(
          text:
              'Documentación › ${widget.document.category} › ${widget.document.title}',
        ),

        const SizedBox(height: 18),

        DocumentMetadataCard(document: widget.document),

        const SizedBox(height: 18),

        Row(
          children: [
            const Expanded(
              child: TabBar(
                isScrollable: true,
                dividerColor: Colors.transparent,
                tabAlignment: TabAlignment.start,
                tabs: [
                  Tab(text: 'Editar'),
                  Tab(text: 'Vista previa'),
                ],
              ),
            ),
            SizedBox(
              width: 140,
              child: AppPrimaryButton(
                label: _isSaving ? 'Guardando...' : 'Guardar',
                onPressed:
                    (!_hasChanges || !_hasValidContent || _isSaving)
                        ? null
                        : _saveChanges,
              ),
            ),
          ],
        ),

        const SizedBox(height: 20),

        Expanded(
          child: TabBarView(
            children: [
              Container(
                decoration: BoxDecoration(
                  border: Border.all(
                    color: Theme.of(context).dividerColor,
                  ),
                ),
                padding: const EdgeInsets.all(20),
                child: TextField(
                  controller: _controller,
                  autofocus: false, // ✅ IMPORTANTÍSIMO
                  maxLines: null,
                  expands: true,
                  decoration: const InputDecoration.collapsed(
                    hintText: '',
                  ),
                ),
              ),
              DocumentMarkdownCard(
                markdown: _controller.text,
                scrollable: true,
                emptyMessage:
                    'La vista previa aparecerá cuando escribas contenido Markdown.',
              ),
            ],
          ),
        ),
      ],
    ),
  ),
);
  }
}