import 'dart:math' as math;
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:monk_doc/core/constants/app_breakpoints.dart';
import 'package:monk_doc/core/notifications/app_notifications.dart';
import 'package:monk_doc/core/router/app_route_names.dart';
import 'package:monk_doc/core/widgets/app_buttons.dart';
import 'package:monk_doc/core/widgets/async_state_widgets.dart';
import 'package:monk_doc/core/widgets/breadcrumbs.dart';
import 'package:monk_doc/core/widgets/page_container.dart';
import 'package:monk_doc/features/documents/data/application/documents_controller.dart';
import 'package:monk_doc/features/documents/presentation/screens/document_detail/document_detail_utils.dart';
import 'package:monk_doc/features/documents/presentation/screens/document_detail/markdown_editor_utils.dart';
import 'package:monk_doc/features/documents/presentation/screens/document_detail/widgets/category_selector.dart';
import 'package:monk_doc/features/documents/presentation/screens/document_detail/widgets/document_info_section.dart';
import 'package:monk_doc/features/documents/presentation/screens/document_detail/widgets/editor_content.dart';
import 'package:monk_doc/features/documents/presentation/screens/document_detail/widgets/editor_toolbar.dart';
import 'package:monk_doc/features/documents/presentation/widgets/document_markdown_card.dart';
import 'package:monk_doc/features/documents/presentation/widgets/document_metadata_card.dart';
import 'package:monk_doc/shared/enums/ui_state_variant.dart';
import 'package:monk_doc/shared/models/document_detail.dart';
import 'package:monk_doc/shared/providers/app_providers.dart';
import 'package:monk_doc/shared/providers/document_access_policy_provider.dart';

enum _DocMode { view, edit }

enum DocumentOpenContext { defaultContext, mine, shared }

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

    return PopScope(
      canPop: _mode == _DocMode.view,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop || _mode != _DocMode.edit) return;
        await _cancelEdit();
      },
      child: PageContainer(
        child: docAsync.when(
          loading: () => const LoadingStateView(),
          error: (_, _) =>
              const ErrorStateView(message: 'No pudimos cargar el documento.'),
          data: (doc) {
            _latestDoc = doc;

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
                onSaved: _exitEditToPreview,
                onCancel: _cancelEdit,
              );
            }

            return _ViewBody(
              document: doc,
              openedFrom: widget.openedFrom,
              onEditPressed: () => _enterEditMode(doc),
            );
          },
        ),
      ),
    );
  }

  Future<void> _enterEditMode(DocumentDetail doc) async {
    try {
      await ref.read(documentsControllerProvider).lock(doc.id);

      if (!mounted) return;

      setState(() => _mode = _DocMode.edit);
    } catch (e) {
      if (!mounted) return;

      showAppError(context, e);
    }
  }

  Future<void> _cancelEdit() async {
    try {
      final doc = _latestDoc;
      if (doc != null) {
        await ref.read(documentsControllerProvider).unlock(doc.id);
      }
    } catch (error) {
      if (mounted) {
        showAppError(context, error);
      }
    }
    if (!mounted) return;
    _exitEditToPreview();
  }

  void _exitEditToPreview() {
    final uri = GoRouterState.of(context).uri;
    final source = uri.queryParameters['source'];
    final queryParameters = <String, String>{};
    if (source != null && source.isNotEmpty) {
      queryParameters['source'] = source;
    }

    if (uri.queryParameters['edit'] == 'true') {
      context.replaceNamed(
        AppRouteNames.documentDetail,
        pathParameters: {'documentId': widget.documentId},
        queryParameters: queryParameters,
      );
      return;
    }

    setState(() => _mode = _DocMode.view);
  }
}

class _ViewBody extends ConsumerWidget {
  const _ViewBody({
    required this.document,
    required this.openedFrom,
    required this.onEditPressed,
  });

  final DocumentDetail document;
  final DocumentOpenContext openedFrom;
  final VoidCallback onEditPressed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentUser = ref.read(appSessionProvider).currentUser;
    final policy = ref.read(documentAccessPolicyProvider);
    final canEditNow = policy.canEditNow(document, currentUser);
    final canUnlock = policy.canUnlockDocument(document, currentUser);
    final isLockedByOther = policy.isLockedByOther(document, currentUser);

    final hasUnpublishedChanges =
        openedFrom != DocumentOpenContext.shared &&
        document.markdownContent.trim().isNotEmpty &&
        document.markdownContent.trim() !=
            document.publishedMarkdownContent.trim();

    final unpublishedChangesMessage = document.status == 'Rechazado'
        ? 'Este documento tiene cambios rechazados. Revisá el feedback y corregilo antes de volver a enviarlo a revisión.'
        : 'Este documento tiene cambios sin publicar. Enviá el documento a revisión para que puedan aprobarlos.';

    final isLegacySharedView =
        openedFrom == DocumentOpenContext.defaultContext &&
        !document.isOwnedBy(currentUser.id);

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
        DocumentMetadataCard(document: document, statusLabel: statusLabel),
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
        LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxWidth < AppBreakpoints.tablet;
            final actions = <Widget>[
              _DocumentActionSlot(
                compact: compact,
                width: 150,
                child: AppPrimaryButton(
                  label: 'Editar',
                  onPressed: canEditNow ? onEditPressed : null,
                ),
              ),
              _DocumentActionSlot(
                compact: compact,
                width: 180,
                child: AppSecondaryButton(
                  label: 'Historial',
                  onPressed: () => context.goNamed(
                    AppRouteNames.versionsHistory,
                    pathParameters: {'documentId': document.id},
                  ),
                ),
              ),
              _DocumentActionSlot(
                compact: compact,
                width: 200,
                child: AppSecondaryButton(
                  label: 'Enviar a revisión',
                  onPressed: policy.canSubmitReview(document, currentUser)
                      ? () => onSendToReview(context, ref, document)
                      : null,
                ),
              ),
              if (canUnlock)
                _DocumentActionSlot(
                  compact: compact,
                  width: 180,
                  child: AppSecondaryButton(
                    label: 'Desbloquear',
                    onPressed: () => onUnlockPressed(context, ref, document),
                  ),
                ),
              _DocumentActionSlot(
                compact: compact,
                width: 200,
                child: _DeleteDocumentButton(
                  enabled: canEditNow,
                  onTap: () => confirmDelete(context, ref, document),
                ),
              ),
            ];

            if (compact) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: actions,
              );
            }

            return Wrap(spacing: 12, runSpacing: 12, children: actions);
          },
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

class _DocumentActionSlot extends StatelessWidget {
  const _DocumentActionSlot({
    required this.child,
    required this.compact,
    required this.width,
  });

  final Widget child;
  final bool compact;
  final double width;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: compact ? double.infinity : width,
      child: Padding(
        padding: EdgeInsets.only(bottom: compact ? 12 : 0),
        child: child,
      ),
    );
  }
}

class _DeleteDocumentButton extends StatelessWidget {
  const _DeleteDocumentButton({required this.enabled, required this.onTap});

  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: enabled ? onTap : null,
        splashColor: Colors.red.withValues(alpha: 0.1),
        child: Container(
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.red),
            borderRadius: BorderRadius.zero,
          ),
          child: const Text(
            'Eliminar',
            style: TextStyle(color: Colors.red, fontWeight: FontWeight.w500),
          ),
        ),
      ),
    );
  }
}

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
      await ref
          .read(documentsControllerProvider)
          .saveAndUnlock(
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
            DocumentInfoSection(
              document: widget.document.copyWith(
                category: _selectedCategory,
                parentId: _selectedParentId,
              ),
              show: _showDocumentInfo,
              onToggle: () {
                setState(() {
                  _showDocumentInfo = !_showDocumentInfo;
                });
              },
              categorySelector: CategorySelector(
                selectedParentId: _selectedParentId,
                selectedCategory: _selectedCategory,
                originalParentId: widget.document.parentId,
                originalCategory: widget.document.category,
                onChanged: (parentId, category) {
                  setState(() {
                    _selectedParentId = parentId;
                    _selectedCategory = category;
                  });
                },
              ),
            ),
            const SizedBox(height: 18),
            _buildEditorHeader(context),
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerLeft,
              child: EditorToolbar(
                onBold: () => MarkdownEditorUtils.applyWrappedFormat(
                  controller: _controller,
                  focusNode: _editorFocusNode,
                  selection: _effectiveSelection(),
                  prefix: '**',
                  suffix: '**',
                  placeholder: 'texto en negrita',
                ),
                onItalic: () => MarkdownEditorUtils.applyWrappedFormat(
                  controller: _controller,
                  focusNode: _editorFocusNode,
                  selection: _effectiveSelection(),
                  prefix: '*',
                  suffix: '*',
                  placeholder: 'texto en cursiva',
                ),
                onHeading: () => MarkdownEditorUtils.applyHeading(
                  controller: _controller,
                  focusNode: _editorFocusNode,
                  selection: _effectiveSelection(),
                ),
                onList: () => MarkdownEditorUtils.applyList(
                  controller: _controller,
                  focusNode: _editorFocusNode,
                  selection: _effectiveSelection(),
                ),
                onCode: () => MarkdownEditorUtils.applyWrappedFormat(
                  controller: _controller,
                  focusNode: _editorFocusNode,
                  selection: _effectiveSelection(),
                  prefix: '`',
                  suffix: '`',
                  placeholder: 'codigo',
                ),
                onNormal: () => MarkdownEditorUtils.applyNormalText(
                  controller: _controller,
                  focusNode: _editorFocusNode,
                  selection: _effectiveSelection(),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: EditorContent(
                controller: _controller,
                focusNode: _editorFocusNode,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
