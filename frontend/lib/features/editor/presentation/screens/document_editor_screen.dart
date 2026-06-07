import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:monk_doc/core/widgets/app_buttons.dart';
import 'package:monk_doc/core/widgets/app_feedback.dart';
import 'package:monk_doc/core/widgets/async_state_widgets.dart';
import 'package:monk_doc/core/widgets/breadcrumbs.dart';
import 'package:monk_doc/core/widgets/page_container.dart';
import 'package:monk_doc/features/documents/presentation/widgets/document_markdown_card.dart';
import 'package:monk_doc/features/documents/presentation/widgets/document_metadata_card.dart';
import 'package:monk_doc/shared/models/document_detail.dart';
import 'package:monk_doc/shared/models/document_node.dart';
import 'package:monk_doc/shared/providers/document_access_policy_provider.dart';
import 'package:monk_doc/shared/providers/app_providers.dart' as providers;
import 'package:monk_doc/shared/providers/firestore_provider.dart';

/// Editor reactivo: usa StreamProvider para mantener sincronización en tiempo real
class DocumentEditorScreen extends ConsumerStatefulWidget {
  const DocumentEditorScreen({required this.documentId, super.key});

  final String documentId;

  @override
  ConsumerState<DocumentEditorScreen> createState() =>
      _DocumentEditorScreenState();
}

class _DocumentEditorScreenState extends ConsumerState<DocumentEditorScreen> {
  bool _lockRequested = false; //

  @override
  Widget build(BuildContext context) {
    final docAsync = ref.watch(
        providers.firestoreDocumentDetailStreamProvider(widget.documentId),
    );

    return PageContainer(
      child: docAsync.when(
        loading: () => const LoadingStateView(),
        error: (e, _) =>
            const ErrorStateView(message: 'No pudimos abrir el editor.'),
        data: (doc) {
          final currentUser = ref
              .read(providers.appSessionProvider)
              .currentUser;
          final policy = ref.read(documentAccessPolicyProvider);

          // bloquear entrada si lock válido (otro usuario)
          if (policy.isLockedByOther(doc, currentUser)) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!context.mounted) return;

              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(doc.lockLabel ?? 'Documento en edición'),
                ),
              );

              context.pop();
            });
            return const SizedBox();
          }
          // LOCK AUTOMÁTICO AL ENTRAR
          else if (!doc.isLockedValid && !_lockRequested) {
            _lockRequested = true;

            WidgetsBinding.instance.addPostFrameCallback((_) async {
              try {
                await ref
                    .read(providers.appSessionProvider.notifier)
                    .lockDocument(documentId: doc.id);
              } catch (_) {
                _lockRequested = false; // 👈 CLAVE

                if (!context.mounted) return;

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Documento en edición')),
                );

                context.pop();
              }
            });
          }

          return _EditorTabs(
            key: ValueKey(doc.id + doc.versionLabel),
            document: doc,
          );
        },
      ),
    );
  }
}

class _EditorTabs extends ConsumerStatefulWidget {
  const _EditorTabs({required this.document, super.key});

  final DocumentDetail document;

  @override
  ConsumerState<_EditorTabs> createState() => _EditorTabsState();
}

class _EditorTabsState extends ConsumerState<_EditorTabs> {
  late final FocusScopeNode _focusScope;
  late final FocusNode _editorFocusNode;
  late final TextEditingController _controller;
  bool _isSaving = false;
  bool _showDocumentInfo = false;
  late String _selectedParentId;
  late String _selectedCategory;
  TextSelection? _lastSelection;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.document.markdownContent);

    _editorFocusNode = FocusNode();
    _selectedParentId = widget.document.parentId;
    _selectedCategory = widget.document.category;
    _lastSelection = TextSelection.collapsed(
      offset: widget.document.markdownContent.length,
    );

    _controller.addListener(() {
      _rememberSelection(_controller.selection);
      if (mounted) setState(() {});
    });

    _focusScope = FocusScopeNode();

    // ✅ habilitar foco SOLO después de que la vista es estable
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _focusScope.canRequestFocus = true;
      }
    });
  }

  /// Si esta desbloqueado → bloquea. Si otro lo bloqueó → error.
  Future<void> _onEditorFocus() async {
    final latestDoc = ref
        .read(providers.firestoreDocumentDetailProvider(widget.document.id))
        .value;

    if (latestDoc == null || latestDoc.isLockedValid) return;

    try {
      await ref
          .read(providers.appSessionProvider.notifier)
          .lockDocument(documentId: latestDoc.id);
    } catch (_) {
      if (!mounted) return;
      showAppSnackBar(context, 'Otro usuario edita este documento.');
      context.pop();
    }
  }

  @override
  void didUpdateWidget(covariant _EditorTabs oldWidget) {
    super.didUpdateWidget(oldWidget);

    final newContent = widget.document.markdownContent;
    final currentText = _controller.text;

    // ✅ SOLO actualizar si el contenido realmente cambió en backend
    if (newContent != oldWidget.document.markdownContent) {
      // ✅ y evitar pisar lo que el usuario está escribiendo
      if (currentText != newContent) {
        _controller.value = TextEditingValue(
          text: newContent,
          selection: TextSelection.collapsed(offset: newContent.length),
        );
      }
    }
  }

  @override
  void dispose() {
    _focusScope.dispose();
    _editorFocusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

 
bool get _hasChanges {
  final current = _normalize(_controller.text);
  final original = _normalize(widget.document.markdownContent);

  return current != original ||
      _selectedCategory != widget.document.category ||
      _selectedParentId != widget.document.parentId;
}


  bool get _hasValidContent => _controller.text.trim().isNotEmpty;

  /// Caundo Guarda cambios el back desbloquea el bloquedo de edicion.
  /// Si usuario vuelve a editar → _onEditorFocus() lo bloquea.
  Future<void> _saveChanges() async {
    if (!_hasValidContent) {
      showAppSnackBar(context, 'Contenido no puede estar vacío.');
      return;
    }

    if (!_hasChanges) {
      showAppSnackBar(context, 'Sin cambios para guardar.');
      return;
    }

    final currentUser = ref.read(providers.appSessionProvider).currentUser;

    if (widget.document.isLockedValid &&
        widget.document.lockedByUserId != currentUser.id) {
      showAppSnackBar(context, 'Documento bloqueado.');
      return;
    }

    setState(() => _isSaving = true);

    try {
      final latestDoc = ref
          .read(providers.firestoreDocumentDetailProvider(widget.document.id))
          .value;

      // Cloud Function: guarda + desbloquea automático
      await ProviderScope.containerOf(context, listen: false)
          .read(providers.appSessionProvider.notifier)
          .saveDocumentAndUnlock(
            documentId: latestDoc!.id,
            markdown: _controller.text,
            category: _selectedCategory,
            parentId: _selectedParentId,
          );

      if (!mounted) return;

      // Usuario sigue en editor
      showAppSnackBar(context, 'Cambios guardados.');
    } catch (e) {
      if (!mounted) return;

      if (e is FirebaseFunctionsException) {
        showAppSnackBar(context, e.message ?? 'Error del servidor');
      } else {
        showAppSnackBar(context, 'No pudimos guardar los cambios.');
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  } //Save changes

  // ---------------------------------------------------------------------------
  // Formatting helpers
  // ---------------------------------------------------------------------------

  TextSelection _normalizedSelection() {
    final selection = _controller.selection;
    if (!selection.isValid) {
      final offset = _controller.text.length;
      return TextSelection.collapsed(offset: offset);
    }
    final start = math.max(0, selection.start);
    final end = math.max(start, selection.end);
    return TextSelection(baseOffset: start, extentOffset: end);
  }

  TextSelection _effectiveSelection() {
    final current = _normalizedSelection();
    if (!current.isCollapsed) {
      _rememberSelection(current);
      return current;
    }
    final previous = _lastSelection;
    if (previous != null &&
        !previous.isCollapsed &&
        previous.end <= _controller.text.length) {
      return previous;
    }
    return current;
  }

  void _rememberSelection(TextSelection selection) {
    if (selection.isValid) {
      _lastSelection = selection;
    }
  }

  void _applyWrappedFormat({
    required String prefix,
    required String suffix,
    required String placeholder,
  }) {
    final selection = _effectiveSelection();
    final selectedText = _controller.text.substring(
      selection.start,
      selection.end,
    );
    final content = selectedText.isEmpty ? placeholder : selectedText;
    final replacement = '$prefix$content$suffix';
    final text = _controller.text.replaceRange(
      selection.start,
      selection.end,
      replacement,
    );

    final placeholderStart = selection.start + prefix.length;
    final placeholderEnd = placeholderStart + content.length;

    _controller.value = _controller.value.copyWith(
      text: text,
      selection: TextSelection(
        baseOffset: placeholderStart,
        extentOffset: placeholderEnd,
      ),
      composing: TextRange.empty,
    );
    _rememberSelection(_controller.selection);
    _editorFocusNode.requestFocus();
  }

  void _applyHeading() {
    final selection = _effectiveSelection();
    final selectedText = _controller.text
        .substring(selection.start, selection.end)
        .trim();
    final content = selectedText.isEmpty ? 'Título' : selectedText;
    final replacement = '# $content';
    final text = _controller.text.replaceRange(
      selection.start,
      selection.end,
      replacement,
    );

    _controller.value = _controller.value.copyWith(
      text: text,
      selection: TextSelection(
        baseOffset: selection.start + 2,
        extentOffset: selection.start + 2 + content.length,
      ),
      composing: TextRange.empty,
    );
    _rememberSelection(_controller.selection);
    _editorFocusNode.requestFocus();
  }

  void _applyList() {
    final selection = _effectiveSelection();
    final selectedText = _controller.text.substring(
      selection.start,
      selection.end,
    );
    final content = selectedText.isEmpty ? 'Item de lista' : selectedText;
    final lines = content
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .map((line) => line.startsWith('- ') ? line : '- $line')
        .join('\n');

    final text = _controller.text.replaceRange(
      selection.start,
      selection.end,
      lines,
    );
    _controller.value = _controller.value.copyWith(
      text: text,
      selection: TextSelection(
        baseOffset: selection.start,
        extentOffset: selection.start + lines.length,
      ),
      composing: TextRange.empty,
    );
    _rememberSelection(_controller.selection);
    _editorFocusNode.requestFocus();
  }

  void _applyNormalText() {
    final selection = _effectiveSelection();
    final selectedText = _controller.text.substring(
      selection.start,
      selection.end,
    );
    String replacement = selectedText;
    if (selectedText.startsWith('**') &&
        selectedText.endsWith('**') &&
        selectedText.length >= 4) {
      replacement = selectedText.substring(2, selectedText.length - 2);
    } else if (selectedText.startsWith('# ')) {
      replacement = selectedText.substring(2);
    } else if (selectedText.startsWith('*') &&
        selectedText.endsWith('*') &&
        selectedText.length >= 2) {
      replacement = selectedText.substring(1, selectedText.length - 1);
    } else if (selectedText.startsWith('`') &&
        selectedText.endsWith('`') &&
        selectedText.length >= 2) {
      replacement = selectedText.substring(1, selectedText.length - 1);
    } else if (selectedText.startsWith('- ')) {
      replacement = selectedText.substring(2);
    }

    if (selection.isCollapsed || replacement == selectedText) {
      _controller.selection = TextSelection.collapsed(offset: selection.end);
      _rememberSelection(_controller.selection);
      _editorFocusNode.requestFocus();
      return;
    }

    final text = _controller.text.replaceRange(
      selection.start,
      selection.end,
      replacement,
    );
    _controller.value = _controller.value.copyWith(
      text: text,
      selection: TextSelection(
        baseOffset: selection.start,
        extentOffset: selection.start + replacement.length,
      ),
      composing: TextRange.empty,
    );
    _rememberSelection(_controller.selection);
    _editorFocusNode.requestFocus();
  }

  // ---------------------------------------------------------------------------
  // UI builders
  // ---------------------------------------------------------------------------

  Widget _buildFormatButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
  }) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon),
      label: Text(label),
    );
  }

  List<DropdownMenuItem<String>> _buildCategoryItems(
    List<DocumentNode> folders,
  ) {
    final items = <DropdownMenuItem<String>>[
      DropdownMenuItem<String>(
        value: '',
        child: Text(
          widget.document.parentId.isEmpty && _selectedCategory.isNotEmpty
              ? _selectedCategory
              : 'Documentación',
          overflow: TextOverflow.ellipsis,
        ),
      ),
    ];
    items.addAll(
      folders.map(
        (folder) => DropdownMenuItem<String>(
          value: folder.id,
          child: Text(folder.name, overflow: TextOverflow.ellipsis),
        ),
      ),
    );
    final hasCurrentFolder = items.any(
      (item) => item.value == _selectedParentId,
    );
    if (!hasCurrentFolder && _selectedParentId.isNotEmpty) {
      items.add(
        DropdownMenuItem<String>(
          value: _selectedParentId,
          child: Text(_selectedCategory, overflow: TextOverflow.ellipsis),
        ),
      );
    }
    return items;
  }

  Widget _buildCategorySelector() {
    final foldersAsync = ref.watch(firestoreFoldersProvider);
    return foldersAsync.when(
      data: (folders) {
        final items = _buildCategoryItems(folders);
        final currentValue =
            items.any((item) => item.value == _selectedParentId)
            ? _selectedParentId
            : '';
        return SizedBox(
          width: 320,
          child: DropdownButtonFormField<String>(
            key: ValueKey(currentValue),
            initialValue: currentValue,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Categoría',
              border: OutlineInputBorder(),
            ),
            items: items,
            onChanged: (value) {
              if (value == null) return;
              if (value.isEmpty) {
                setState(() {
                  _selectedParentId = '';
                  _selectedCategory =
                      widget.document.parentId.isEmpty &&
                          widget.document.category.isNotEmpty
                      ? widget.document.category
                      : 'Documentación';
                });
                return;
              }
              final selectedFolder = folders.firstWhere(
                (folder) => folder.id == value,
              );
              setState(() {
                _selectedParentId = selectedFolder.id;
                _selectedCategory = selectedFolder.name;
              });
            },
          ),
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (e, _) => const SizedBox.shrink(),
    );
  }

  Widget _buildDocumentInfoSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        OutlinedButton.icon(
          onPressed: () =>
              setState(() => _showDocumentInfo = !_showDocumentInfo),
          icon: Icon(_showDocumentInfo ? Icons.expand_less : Icons.expand_more),
          label: Text(
            _showDocumentInfo ? 'Ocultar información' : 'Mostrar información',
          ),
        ),
        if (_showDocumentInfo) ...[
          const SizedBox(height: 12),
          DocumentMetadataCard(
            document: widget.document.copyWith(
              category: _selectedCategory,
              parentId: _selectedParentId,
            ),
          ),
          const SizedBox(height: 12),
          _buildCategorySelector(),
        ],
      ],
    );
  }

  Widget _buildEditorHeader(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 760;
        final saveButton = SizedBox(
          width: compact ? double.infinity : 160,
          child: AppPrimaryButton(
            label: _isSaving ? 'Guardando...' : 'Guardar',
            onPressed: (!_hasChanges || !_hasValidContent || _isSaving)
                ? null
                : _saveChanges,
          ),
        );
        if (compact) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const TabBar(
                isScrollable: true,
                dividerColor: Colors.transparent,
                tabAlignment: TabAlignment.start,
                tabs: [
                  Tab(text: 'Editar'),
                  Tab(text: 'Vista previa'),
                ],
              ),
              const SizedBox(height: 12),
              saveButton,
            ],
          );
        }
        return Row(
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
            const SizedBox(width: 16),
            saveButton,
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return FocusScope(
      node: _focusScope,
      child: DefaultTabController(
        length: 2,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Breadcrumbs(
              text:
                  'Documentación › $_selectedCategory › ${widget.document.title}',
            ),
            const SizedBox(height: 12),
            _buildDocumentInfoSection(),
            const SizedBox(height: 18),
            _buildEditorHeader(context),
            const SizedBox(height: 16),
            Expanded(
              child: TabBarView(
                children: [
                  Column(
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _buildFormatButton(
                              icon: Icons.format_bold,
                              label: 'Negrita',
                              onPressed: () => _applyWrappedFormat(
                                prefix: '**',
                                suffix: '**',
                                placeholder: 'texto en negrita',
                              ),
                            ),
                            _buildFormatButton(
                              icon: Icons.format_italic,
                              label: 'Cursiva',
                              onPressed: () => _applyWrappedFormat(
                                prefix: '*',
                                suffix: '*',
                                placeholder: 'texto en cursiva',
                              ),
                            ),
                            _buildFormatButton(
                              icon: Icons.title,
                              label: 'Título',
                              onPressed: _applyHeading,
                            ),
                            _buildFormatButton(
                              icon: Icons.format_list_bulleted,
                              label: 'Lista',
                              onPressed: _applyList,
                            ),
                            _buildFormatButton(
                              icon: Icons.code,
                              label: 'Código',
                              onPressed: () => _applyWrappedFormat(
                                prefix: '`',
                                suffix: '`',
                                placeholder: 'código',
                              ),
                            ),
                            _buildFormatButton(
                              icon: Icons.text_fields,
                              label: 'Texto normal',
                              onPressed: _applyNormalText,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: Theme.of(context).dividerColor,
                            ),
                          ),
                          padding: const EdgeInsets.all(20),
                          child: TextField(
                            controller: _controller,
                            focusNode: _editorFocusNode,
                            autofocus: false,
                            maxLines: null,
                            expands: true,
                            onTap: _onEditorFocus,
                            decoration: const InputDecoration.collapsed(
                              hintText: 'Escribí el contenido del documento.',
                            ),
                          ),
                        ),
                      ),
                    ],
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

  
String _normalize(String text) {
  return text
      .trim()
      .replaceAll('\r\n', '\n')
      .replaceAll(RegExp(r'\n{3,}'), '\n\n');
}

}
