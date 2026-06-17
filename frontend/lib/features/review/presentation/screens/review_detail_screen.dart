import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:monk_doc/core/constants/app_breakpoints.dart';
import 'package:monk_doc/core/notifications/app_notifications.dart';
import 'package:monk_doc/core/router/app_route_names.dart';
import 'package:monk_doc/core/theme/app_colors.dart';
import 'package:monk_doc/core/widgets/app_buttons.dart';
import 'package:monk_doc/core/widgets/async_state_widgets.dart';
import 'package:monk_doc/core/widgets/page_container.dart';
import 'package:monk_doc/features/documents/presentation/widgets/document_markdown_card.dart';
import 'package:monk_doc/features/documents/presentation/widgets/document_metadata_card.dart';
import 'package:monk_doc/shared/enums/ui_state_variant.dart';
import 'package:monk_doc/shared/models/document_detail.dart';
import 'package:monk_doc/shared/models/document_version.dart';
import 'package:monk_doc/shared/models/review_request.dart';
import 'package:monk_doc/shared/models/user_role.dart';
import 'package:monk_doc/shared/providers/app_providers.dart';

class ReviewDetailScreen extends ConsumerWidget {
  const ReviewDetailScreen({
    required this.reviewId,
    required this.variant,
    super.key,
  });

  final String reviewId;
  final UiStateVariant variant;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentUser = ref.watch(appSessionProvider).currentUser;
    final review = ref.watch(
      reviewDetailProvider((id: reviewId, variant: variant)),
    );

    return PageContainer(
      child: review.when(
        data: (item) => _ReviewDetailView(
          review: item,
          canManageReview: currentUser.role.isAdminRole,
        ),
        error: (_, _) =>
            const ErrorStateView(message: 'No pudimos cargar la revisiÃ³n.'),
        loading: () => const LoadingStateView(),
      ),
    );
  }
}

class _ReviewDetailView extends ConsumerWidget {
  const _ReviewDetailView({
    required this.review,
    required this.canManageReview,
  });

  final ReviewRequest review;
  final bool canManageReview;

  bool get _isPlaceholder => review.id == 'empty';

  void _refreshReviewedDocument(WidgetRef ref) {
    ref.invalidate(firestoreDocumentDetailStreamProvider(review.documentId));
    ref.invalidate(firestoreDocumentVersionsProvider(review.documentId));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final document = ref.watch(
      firestoreDocumentDetailStreamProvider(review.documentId),
    );

    if (review.status != 'Pendiente') {
      return document.when(
        data: (item) => _ClosedReviewView(review: review, document: item),
        error: (_, _) =>
            const ErrorStateView(message: 'No pudimos cargar el documento.'),
        loading: () => const LoadingStateView(),
      );
    }

    return document.when(
      data: (item) {
        final versions = ref.watch(
          firestoreDocumentVersionsProvider(review.documentId),
        );

        return LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxWidth < AppBreakpoints.desktop;

            return ListView(
              children: [
                if (compact)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Revisar documento',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      if (!_isPlaceholder && canManageReview) ...[
                        const SizedBox(height: 16),
                        Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          children: [
                            SizedBox(
                              width: 160,
                              child: AppPrimaryButton(
                                label: 'Aprobar',
                                onPressed: () =>
                                    _confirmApproveDialog(context, ref),
                              ),
                            ),
                            SizedBox(
                              width: 160,
                              child: AppPrimaryButton(
                                label: 'Rechazar',
                                onPressed: () =>
                                    _confirmRejectDialog(context, ref),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  )
                else
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Revisar documento',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      if (!_isPlaceholder && canManageReview)
                        Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          children: [
                            SizedBox(
                              width: 140,
                              child: AppPrimaryButton(
                                label: 'Aprobar',
                                onPressed: () =>
                                    _confirmApproveDialog(context, ref),
                              ),
                            ),
                            SizedBox(
                              width: 140,
                              child: AppPrimaryButton(
                                label: 'Rechazar',
                                onPressed: () =>
                                    _confirmRejectDialog(context, ref),
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                const SizedBox(height: 24),
                if (!_isPlaceholder) ...[
                  Text(
                    review.documentName,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  if (review.reviewedVersionId != null &&
                      review.reviewedVersionId!.isNotEmpty)
                    Text(
                      'VersiÃ³n revisada: ${review.reviewedVersionId}',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  const SizedBox(height: 24),
                  versions.when(
                    data: (items) {
                      if (items.isEmpty) {
                        return const EmptyStateView(
                          title: 'Sin comparaciÃ³n',
                          message:
                              'No hay versiones disponibles para esta revisiÃ³n.',
                        );
                      }

                      final reviewedVersion = _resolveReviewedVersion(items);
                      if (reviewedVersion == null) {
                        return const ErrorStateView(
                          message:
                              'No pudimos resolver la versiÃ³n enviada a revisiÃ³n.',
                        );
                      }

                      final hasPublishedVersion =
                          (item.publishedVersionId ?? '').trim().isNotEmpty;
                      if (!hasPublishedVersion) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'VersiÃ³n enviada a revisiÃ³n',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            const SizedBox(height: 12),
                            DocumentMarkdownCard(
                              markdown: reviewedVersion.markdownContent ?? '',
                              scrollable: true,
                            ),
                          ],
                        );
                      }

                      final baseVersion = _resolveBaseVersion(
                        items,
                        reviewedVersion,
                      );
                      if (baseVersion == null) {
                        return const EmptyStateView(
                          title: 'Sin comparaciÃ³n',
                          message:
                              'No hay una versiÃ³n base disponible para comparar esta revisiÃ³n.',
                        );
                      }

                      final oldTitle =
                          reviewedVersion.baseVersionId != null &&
                              reviewedVersion.baseVersionId!.isNotEmpty
                          ? 'VersiÃ³n base'
                          : 'VersiÃ³n anterior';

                      return _GitDiffPreview(
                        oldTitle: oldTitle,
                        newTitle: 'VersiÃ³n enviada a revisiÃ³n',
                        oldContent: baseVersion.markdownContent ?? '',
                        newContent: reviewedVersion.markdownContent ?? '',
                      );
                    },
                    loading: () => const LoadingStateView(),
                    error: (_, _) => const ErrorStateView(
                      message: 'No pudimos cargar versiones.',
                    ),
                  ),
                ],
              ],
            );
          },
        );
      },
      error: (_, _) =>
          const ErrorStateView(message: 'No pudimos cargar el documento.'),
      loading: () => const LoadingStateView(),
    );
  }

  DocumentVersion? _resolveReviewedVersion(List<DocumentVersion> versions) {
    final reviewedVersionId = review.reviewedVersionId;
    if (reviewedVersionId != null && reviewedVersionId.isNotEmpty) {
      for (final version in versions) {
        if (version.id == reviewedVersionId) {
          return version;
        }
      }
    }

    for (final version in versions) {
      if (version.isCurrent) {
        return version;
      }
    }

    return versions.isEmpty ? null : versions.first;
  }

  DocumentVersion? _resolveBaseVersion(
    List<DocumentVersion> versions,
    DocumentVersion reviewedVersion,
  ) {
    final baseVersionId = reviewedVersion.baseVersionId;
    if (baseVersionId != null && baseVersionId.isNotEmpty) {
      for (final version in versions) {
        if (version.id == baseVersionId) {
          return version;
        }
      }
    }

    final reviewedVersionNumber = reviewedVersion.versionNumber;
    if (reviewedVersionNumber != null) {
      final ordered = [
        ...versions,
      ]..sort((a, b) => (b.versionNumber ?? 0).compareTo(a.versionNumber ?? 0));

      for (final version in ordered) {
        final versionNumber = version.versionNumber;
        if (version.id == reviewedVersion.id || versionNumber == null) {
          continue;
        }
        if (versionNumber < reviewedVersionNumber) {
          return version;
        }
      }
    }

    for (final version in versions) {
      if (version.id != reviewedVersion.id) {
        return version;
      }
    }

    return null;
  }

  Future<void> _confirmApproveDialog(BuildContext context, WidgetRef ref) {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Aprobar documento'),
          content: const Text(
            'Â¿ConfirmÃ¡s que querÃ©s aprobar este documento?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () async {
                try {
                  final controller = ref.read(appSessionProvider.notifier);
                  await controller.approveReview(review.id);
                  _refreshReviewedDocument(ref);
                } catch (error) {
                  if (!dialogContext.mounted) return;
                  showAppError(dialogContext, error);
                  return;
                }

                if (!context.mounted) return;

                Navigator.of(dialogContext).pop();

                context.goNamed(
                  AppRouteNames.documentDetail,
                  pathParameters: {'documentId': review.documentId},
                );
              },
              child: const Text('Aprobar'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _confirmRejectDialog(BuildContext context, WidgetRef ref) {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Rechazar documento'),
          content: const Text(
            'Â¿ConfirmÃ¡s que querÃ©s rechazar este documento?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () async {
                try {
                  final controller = ref.read(appSessionProvider.notifier);
                  await controller.rejectReview(review.id);
                  _refreshReviewedDocument(ref);
                } catch (error) {
                  if (!dialogContext.mounted) return;
                  showAppError(dialogContext, error);
                  return;
                }

                if (!context.mounted) return;

                Navigator.of(dialogContext).pop();

                context.goNamed(
                  AppRouteNames.documentDetail,
                  pathParameters: {'documentId': review.documentId},
                );
              },
              child: const Text('Rechazar'),
            ),
          ],
        );
      },
    );
  }
}

class _ClosedReviewView extends ConsumerWidget {
  const _ClosedReviewView({required this.review, required this.document});

  final ReviewRequest review;
  final DocumentDetail document;

  String get _statusLabel => switch (review.status) {
    'Rechazada' => 'Rechazado Â· no publicado',
    'Aprobada' => 'Publicado',
    _ => document.status,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (review.status == 'Aprobada') {
      return _buildContent(context, document.publishedMarkdownContent);
    }

    final versions = ref.watch(
      firestoreDocumentVersionsProvider(review.documentId),
    );

    return versions.when(
      data: (items) => _buildContent(context, _resolveRejectedMarkdown(items)),
      error: (_, _) => const ErrorStateView(
        message: 'No pudimos cargar el contenido de la revisiÃ³n.',
      ),
      loading: () => const LoadingStateView(),
    );
  }

  Widget _buildContent(BuildContext context, String markdown) {
    return ListView(
      children: [
        Text(
          'Documento final',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 24),
        DocumentMetadataCard(document: document, statusLabel: _statusLabel),
        const SizedBox(height: 24),
        DocumentMarkdownCard(markdown: markdown, scrollable: true),
      ],
    );
  }

  String _resolveRejectedMarkdown(List<DocumentVersion> versions) {
    final reviewedVersionId = review.reviewedVersionId;
    if (reviewedVersionId != null && reviewedVersionId.isNotEmpty) {
      for (final version in versions) {
        if (version.id == reviewedVersionId) {
          return version.markdownContent ?? document.markdownContent;
        }
      }
    }

    return document.markdownContent;
  }
}

class _GitDiffPreview extends StatelessWidget {
  const _GitDiffPreview({
    required this.oldTitle,
    required this.newTitle,
    required this.oldContent,
    required this.newContent,
  });

  final String oldTitle;
  final String newTitle;
  final String oldContent;
  final String newContent;

  @override
  Widget build(BuildContext context) {
    final oldLines = oldContent.split('\n');
    final newLines = newContent.split('\n');

    final maxLength = oldLines.length > newLines.length
        ? oldLines.length
        : newLines.length;

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < AppBreakpoints.desktop;
        final oldPanel = _DiffPanel(
          title: oldTitle,
          lines: List.generate(maxLength, (index) {
            final oldLine = index < oldLines.length ? oldLines[index] : '';
            final newLine = index < newLines.length ? newLines[index] : '';
            final changed = oldLine != newLine;

            return _DiffLine(
              prefix: changed ? '-' : ' ',
              text: oldLine,
              backgroundColor: changed
                  ? AppColors.danger.withValues(alpha: 0.12)
                  : null,
            );
          }),
        );
        final newPanel = _DiffPanel(
          title: newTitle,
          lines: List.generate(maxLength, (index) {
            final oldLine = index < oldLines.length ? oldLines[index] : '';
            final newLine = index < newLines.length ? newLines[index] : '';
            final changed = oldLine != newLine;

            return _DiffLine(
              prefix: changed ? '+' : ' ',
              text: newLine,
              backgroundColor: changed
                  ? AppColors.success.withValues(alpha: 0.12)
                  : null,
            );
          }),
        );

        if (compact) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [oldPanel, const SizedBox(height: 16), newPanel],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: oldPanel),
            const SizedBox(width: 16),
            Expanded(child: newPanel),
          ],
        );
      },
    );
  }
}

class _DiffPanel extends StatelessWidget {
  const _DiffPanel({required this.title, required this.lines});

  final String title;
  final List<_DiffLine> lines;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 520,
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(title, style: Theme.of(context).textTheme.titleLarge),
          ),
          const Divider(height: 1),
          Expanded(
            child: SingleChildScrollView(child: Column(children: lines)),
          ),
        ],
      ),
    );
  }
}

class _DiffLine extends StatelessWidget {
  const _DiffLine({
    required this.prefix,
    required this.text,
    required this.backgroundColor,
  });

  final String prefix;
  final String text;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: backgroundColor,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 24,
            child: Text(
              prefix,
              style: const TextStyle(fontFamily: 'monospace'),
            ),
          ),
          Expanded(
            child: Text(
              text.isEmpty ? ' ' : text,
              style: const TextStyle(fontFamily: 'monospace'),
            ),
          ),
        ],
      ),
    );
  }
}
