import 'dart:math' as math;
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:monk_doc/core/notifications/app_notifications.dart';
import 'package:monk_doc/core/router/app_route_names.dart';
import 'package:monk_doc/core/widgets/app_buttons.dart';
import 'package:monk_doc/core/widgets/app_feedback.dart';
import 'package:monk_doc/core/widgets/async_state_widgets.dart';
import 'package:monk_doc/core/widgets/breadcrumbs.dart';
import 'package:monk_doc/core/widgets/page_container.dart';
import 'package:monk_doc/features/documents/presentation/widgets/document_markdown_card.dart';
import 'package:monk_doc/features/documents/presentation/widgets/document_metadata_card.dart';
import 'package:monk_doc/shared/enums/ui_state_variant.dart';
import 'package:monk_doc/shared/errors/review_already_pending_exception.dart';
import 'package:monk_doc/shared/models/document_detail.dart';
import 'package:monk_doc/shared/models/document_node.dart';
import 'package:monk_doc/shared/providers/document_access_policy_provider.dart';
import 'package:monk_doc/shared/providers/app_providers.dart';

// Ver documento
// Editar documento
// Guardar documento


enum _DocMode { view, edit } // define dos estados internos de la pantalla lectura y edicion 
enum DocumentOpenContext { defaultContext, mine, shared } // 3 contextos de apertura del documento: default, mine y shared

class DocumentDetailScreen extends ConsumerStatefulWidget {
  const DocumentDetailScreen({
    required this.documentId,
    required this.variant,
    this.startInEdit = false,
    this.openedFrom = DocumentOpenContext.defaultContext,
    super.key,
  });

  final String documentId;
  final UiStateVariant variant;
  final bool startInEdit;
  final DocumentOpenContext openedFrom;

  @override
  ConsumerState<DocumentDetailScreen> createState() =>
      _DocumentDetailScreenState();
}

class _DocumentDetailScreenState extends ConsumerState<DocumentDetailScreen> {
  _DocMode _mode = _DocMode.view;
  bool _startInEditTriggered = false;
  DocumentDetail? _latestDoc;

  @override
  Widget build(BuildContext context) {
    final docAsync = ref.watch(
      firestoreDocumentDetailStreamProvider(widget.documentId),
    );

    return PageContainer(
      child: docAsync.when(
        loading: () => const LoadingStateView(), // firesote sigue cragando 
        error: (_, _) =>
            const ErrorStateView(message: 'No pudimos cargar el documento.'), // no pudo traer el doc
        data: (doc) { // llego el doc 
          _latestDoc = doc;

          // Entra en edicion
          if (widget.startInEdit && !_startInEditTriggered) {
            _startInEditTriggered = true;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) _enterEditMode(doc);
            });
          }

          if (_mode == _DocMode.edit) {
            return _EditBody(
              key: ValueKey(doc.id + doc.versionLabel),
              document: doc,
              onSaved: () => setState(() => _mode = _DocMode.view), // si guarda vuelve a modo vista
              onCancel: _cancelEdit,
            );
          }

          // Si no estoy editando - documento en modo vista 
          return _ViewBody(
            document: doc,
            openedFrom: widget.openedFrom, // desde donde se abrio el doc
            onEditPressed: () => _enterEditMode(doc),
          );
        },
      ),
    );
  }

  // Entra en edicion
  Future<void> _enterEditMode(DocumentDetail doc) async {
    try {
      await ref
          .read(appSessionProvider.notifier)
          .tryEditDocument(document: doc);
      if (!mounted) return;
      setState(() => _mode = _DocMode.edit);
    } catch (e) {
      if (!mounted) return;
      showAppError(context, e);
    }
  }

  // Cancela la edicion, saco el bloqueo y vuelve al modo vista
  Future<void> _cancelEdit() async {
    try {
      final doc = _latestDoc;
      if (doc != null) {
        await ref.read(appSessionProvider.notifier).tryUnlockDocument(doc);
      }
    } catch (_) {}
    if (!mounted) return;
    setState(() => _mode = _DocMode.view);
  }
}

class _ViewBody extends ConsumerWidget {
  const _ViewBody({
    required this.document,
    required this.openedFrom, // desde donde se abrio el doc
    required this.onEditPressed, // Fx que se ejecuta al tocar Editar
  });

  final DocumentDetail document;
  final DocumentOpenContext openedFrom;
  final VoidCallback onEditPressed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentUser = ref.read(appSessionProvider).currentUser;
    final policy = ref.read(documentAccessPolicyProvider); // reglas de permisos
    final canEditNow = policy.canEditNow(document, currentUser); // puede editar este documento ahora?
    final canUnlock = policy.canUnlockDocument(document, currentUser); // puede desbloquear este documento?
    final isLockedByOther = policy.isLockedByOther(document, currentUser);

    // Ve si tiene cambios sin publicar
    final hasUnpublishedChanges = openedFrom != DocumentOpenContext.shared &&
        document.markdownContent.trim().isNotEmpty &&
        document.markdownContent.trim() !=
            document.publishedMarkdownContent.trim();

    final unpublishedChangesMessage = document.status == 'Rechazado'
        ? 'Este documento tiene cambios rechazados. Revisá el feedback y corregilo antes de volver a enviarlo a revisión.'
        : 'Este documento tiene cambios sin publicar. Enviá el documento a revisión para que puedan aprobarlos.';

    final isLegacySharedView =
        openedFrom == DocumentOpenContext.defaultContext &&
        !document.isOwnedBy(currentUser.id);

    // decide si el usuario ve el contenido actual o el publicado
    final contentToShow = switch (openedFrom) {
      DocumentOpenContext.shared => document.publishedMarkdownContent,
      DocumentOpenContext.mine => document.markdownContent,
      DocumentOpenContext.defaultContext =>
        isLegacySharedView || document.status == 'Publicado'
            ? document.publishedMarkdownContent
            : document.markdownContent,
    };
    final statusLabel = openedFrom == DocumentOpenContext.shared
        ? document.status
        : document.editorStatusLabel;

    // UI de la pantalla
    return ListView(
      children: [
        Breadcrumbs(text: '${document.category} / ${document.title}'),
        const SizedBox(height: 16),

        Text(
          document.title,
          style: Theme.of(
            context,
          ).textTheme.displaySmall?.copyWith(fontSize: 28),
        ),

        if (isLockedByOther)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Row(
              children: [
                const Icon(Icons.lock, color: Colors.orange),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Documento en edición por '
                    '${document.lockedByFullName ?? 'otro usuario'}',
                    style: const TextStyle(
                      color: Colors.orange,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          )
        else if (document.isLockedValid)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Row(
              children: [
                const Icon(Icons.lock_outline, color: Colors.blueGrey),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    currentUser.id == document.lockedByUserId
                        ? 'Estás editando este documento.'
                        : 'Documento en edición.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Colors.blueGrey,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 20),

        DocumentMetadataCard(
          document: document,
          statusLabel: statusLabel,
        ),

        if (hasUnpublishedChanges) ...[
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: Colors.orange.withValues(alpha: 0.12),
              border: Border.all(color: Colors.orange),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Row(
              children: [
                const Icon(Icons.warning_amber_rounded, color: Colors.orange),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    unpublishedChangesMessage,
                    style: const TextStyle(
                      color: Colors.orange,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],

        const SizedBox(height: 20),

        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 150,
              child: AppPrimaryButton(
                label: 'Editar',
                onPressed: canEditNow ? onEditPressed : null,
              ),
            ),

            const SizedBox(width: 12),

            SizedBox(
              width: 180,
              child: AppSecondaryButton(
                label: 'Historial',
                onPressed: () => context.goNamed(
                  AppRouteNames.versionsHistory,
                  pathParameters: {'documentId': document.id},
                ),
              ),
            ),

            const SizedBox(width: 12),

            SizedBox(
              width: 200,
              child: AppSecondaryButton(
                label: 'Enviar a revisión',
                onPressed: policy.canSubmitReview(document, currentUser)
                    ? () => _onSendToReview(context, ref, document)
                    : null,
              ),
            ),

            if (canUnlock) ...[
              const SizedBox(width: 12),
              SizedBox(
                width: 180,
                child: AppSecondaryButton(
                  label: 'Desbloquear',
                  onPressed: () => _onUnlockPressed(context, ref, document),
                ),
              ),
            ],

            const Spacer(),

            SizedBox(
              width: 200,
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: canEditNow
                      ? () => _confirmDelete(context, ref, document)
                      : null,
                  splashColor: Colors.red.withValues(alpha: 0.1),
                  child: Container(
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 18,
                    ),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.red),
                      borderRadius: BorderRadius.zero,
                    ),
                    child: const Text(
                      'Eliminar',
                      style: TextStyle(
                        color: Colors.red,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 28),
        const Text('Contenido'),
        const SizedBox(height: 8),
        const Divider(thickness: 2),

        DocumentMarkdownCard(markdown: contentToShow),
      ],
    );
  }
}

// Pantalla de edición de documentos
// Permite modificar contenido Markdown, categoría y guardar cambios en Firestore
class _EditBody extends ConsumerStatefulWidget {
  const _EditBody({
    required this.document,
    required this.onSaved,
    required this.onCancel,
    super.key,
  });

  final DocumentDetail document;
  final VoidCallback onSaved;
  final Future<void> Function() onCancel;

  @override
  ConsumerState<_EditBody> createState() => _EditBodyState();
}

// Controla la lógica de edición del documento
// Maneja cambios de contenido, categorías, vista previa y persistencia
class _EditBodyState extends ConsumerState<_EditBody> {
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

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _focusScope.canRequestFocus = true;
      }
    });
  }

  @override
  void didUpdateWidget(covariant _EditBody oldWidget) {
    super.didUpdateWidget(oldWidget);

    final newContent = widget.document.markdownContent;
    final currentText = _controller.text;

    if (newContent != oldWidget.document.markdownContent &&
        currentText != newContent) {
      _controller.value = TextEditingValue(
        text: newContent,
        selection: TextSelection.collapsed(offset: newContent.length),
      );
    }
  }

  @override
  void dispose() {
    _focusScope.dispose();
    _editorFocusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  bool get _hasChanges =>
      _controller.text != widget.document.markdownContent ||
      _selectedCategory != widget.document.category ||
      _selectedParentId != widget.document.parentId;

  bool get _hasValidContent => _controller.text.trim().isNotEmpty;

  // Valida los cambios y guarda el documento por Cloud Fx
  //Termina y libera el bloqueo
  Future<void> _saveChanges() async {
    if (!_hasValidContent) {
      showAppError(context, 'Contenido no puede estar vacío.');
      return;
    }

    if (!_hasChanges) {
      showAppError(context, 'Sin cambios para guardar.');
      return;
    }

    final currentUser = ref.read(appSessionProvider).currentUser;

    if (widget.document.isLockedValid &&
        widget.document.lockedByUserId != currentUser.id) {
      showAppError(context, 'Documento bloqueado.');
      return;
    }

    setState(() => _isSaving = true);

    try {
      await ref.read(appSessionProvider.notifier).saveDocumentAndUnlock(
            documentId: widget.document.id,
            markdown: _controller.text,
            category: _selectedCategory,
            parentId: _selectedParentId,
          );

      if (!mounted) return;

      showAppSuccess(context, 'Cambios guardados.');
      widget.onSaved();
    } catch (e) {
      if (!mounted) return;

      if (e is FirebaseFunctionsException) {
        showAppError(context, e.message ?? 'Error del servidor');
      } else {
        showAppError(context, 'No pudimos guardar los cambios.');
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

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
      error: (_, _) => const SizedBox.shrink(),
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
            statusLabel: widget.document.editorStatusLabel,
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
        final cancelButton = SizedBox(
          width: compact ? double.infinity : 160,
          child: AppSecondaryButton(
            label: 'Cancelar',
            onPressed: () => widget.onCancel(),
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
              const SizedBox(height: 8),
              cancelButton,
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
            const SizedBox(width: 8),
            cancelButton,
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
}

// Envia el documento a revisión
// Valida el estado actual y notifica al usuario el resultado
Future<void> _onSendToReview(
  BuildContext context,
  WidgetRef ref,
  DocumentDetail document,
) async {
  try {
    await ref
        .read(appSessionProvider.notifier)
        .trySendDocumentToReview(document);

    if (!context.mounted) return;

    showAppSuccess(context, 'Documento enviado a revisión.');
    context.goNamed(AppRouteNames.reviewRequests);
  } catch (error) {
    if (!context.mounted) return;

    if (error is ReviewAlreadyPendingException) {
      await showInfoDialog(
        context: context,
        title: 'Revisión pendiente',
        message:
            'Este documento ya fue enviado a revisión y todavía está pendiente de aprobación o rechazo.',
      );
    } else {
      final rawMessage = error.toString();
      final message = rawMessage.startsWith('Exception: ')
          ? rawMessage.substring('Exception: '.length)
          : 'No se pudo enviar el documento a revisión. Verificá que tenga cambios nuevos y que no exista una revisión pendiente.';
      await showInfoDialog(
        context: context,
        title: 'No pudimos enviar el documento',
        message: message,
      );
    }
  }
}

// Desbloquea el documento
Future<void> _onUnlockPressed(
  BuildContext context,
  WidgetRef ref,
  DocumentDetail document,
) async {
  try {
    await ref.read(appSessionProvider.notifier).tryUnlockDocument(document);

    if (!context.mounted) return;

    showAppSuccess(context, 'Documento desbloqueado.');
  } catch (e) {
    if (!context.mounted) return;
    showAppError(context, e);
  }
}

// Confirma la eliminación del documento
Future<void> _confirmDelete(
  BuildContext context,
  WidgetRef ref,
  DocumentDetail document,
) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) {
      return AlertDialog(
        title: const Text('Eliminar documento'),
        content: const Text('¿Estás seguro? Esta acción no se puede deshacer.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Eliminar'),
          ),
        ],
      );
    },
  );

  if (confirmed != true) return;
  if (!context.mounted) return;

  await _onDeletePressed(context, ref, document.id);
}

// Elimina el documento
Future<void> _onDeletePressed(
  BuildContext context,
  WidgetRef ref,
  String documentId,
) async {
  try {
    await ref.read(appSessionProvider.notifier).tryDeleteDocument(documentId);

    if (!context.mounted) return;

    showAppSuccess(context, 'Documento eliminado correctamente');
    context.goNamed(AppRouteNames.documentsExplorer);
  } catch (e) {
    if (!context.mounted) return;
    showAppError(context, e);
  }
}
