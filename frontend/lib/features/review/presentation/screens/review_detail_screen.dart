import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monk_doc/core/theme/app_colors.dart';
import 'package:monk_doc/core/widgets/app_buttons.dart';
import 'package:monk_doc/core/widgets/app_feedback.dart';
import 'package:monk_doc/core/widgets/async_state_widgets.dart';
import 'package:monk_doc/core/widgets/page_container.dart';
import 'package:monk_doc/shared/enums/ui_state_variant.dart';
import 'package:monk_doc/shared/models/review_request.dart';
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
    final review = ref.watch(
      reviewDetailProvider((id: reviewId, variant: variant)),
    );

    return PageContainer(
      child: review.when(
        data: (item) => _ReviewDetailView(review: item),
        error: (_, _) =>
            const ErrorStateView(message: 'No pudimos cargar la revisión.'),
        loading: () => const LoadingStateView(),
      ),
    );
  }
}

class _ReviewDetailView extends ConsumerWidget {
  const _ReviewDetailView({required this.review});

  final ReviewRequest review;

  bool get _isPlaceholder => review.id == 'empty';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final versions = ref.watch(
      firestoreDocumentVersionsProvider(review.documentId),
    );
    return ListView(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Revisar documento',
              style: Theme.of(context).textTheme.headlineMedium,
            ),

            if (!_isPlaceholder)
              Row(
                children: [
                  SizedBox(
                    width: 140,
                    child: AppPrimaryButton(
                      label: 'Aprobar',
                      onPressed: () => _showDecisionModal(context),
                    ),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    width: 140,
                    child: AppPrimaryButton(
                      label: 'Rechazar',
                      onPressed: () => _showDecisionModal(context),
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
          const SizedBox(height: 24),

          versions.when(
            data: (items) {
              if (items.length < 2) {
                return const EmptyStateView(
                  title: 'Sin comparación',
                  message: 'No hay suficientes versiones para comparar.',
                );
              }

              final currentVersion = items.firstWhere((item) => item.isCurrent);

              final previousVersion = items.firstWhere(
                (item) => !item.isCurrent,
              );

              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _GitDiffPreview(
                      oldContent: previousVersion.markdownContent ?? '',
                      newContent: currentVersion.markdownContent ?? '',
                    ),
                  ),
                  const SizedBox(width: 16),
                ],
              );
            },
            loading: () => const LoadingStateView(),
            error: (_, _) =>
                const ErrorStateView(message: 'No pudimos cargar versiones.'),
          ),
        ],
      ],
    );
  }

  Future<void> _showDecisionModal(BuildContext context) {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return Consumer(
          builder: (_, ref, _) {
            // ✅ CAST EXPLÍCITO → NO vuelve a romper
            final controller = ref.read(appSessionProvider.notifier);

            return Dialog(
              backgroundColor: Colors.transparent,
              child: Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _DecisionRow(
                      color: AppColors.success,
                      icon: Icons.check,
                      title: 'Aprobar documento',
                      message: 'El documento será marcado como aprobado.',
                      buttonLabel: 'Aprobar',
                      onPressed: () async {
                        await controller.approveReview(review.id);

                        if (!context.mounted) return;
                        Navigator.of(dialogContext).pop();
                        showAppSnackBar(context, 'Documento aprobado.');
                      },
                    ),
                    const SizedBox(height: 24),
                    _DecisionRow(
                      color: AppColors.danger,
                      icon: Icons.close,
                      title: 'Rechazar documento',
                      message: 'El documento será devuelto al autor.',
                      buttonLabel: 'Rechazar',
                      onPressed: () async {
                        await controller.rejectReview(review.id);

                        if (!context.mounted) return;
                        Navigator.of(dialogContext).pop();
                        showAppSnackBar(context, 'Documento rechazado.');
                      },
                    ),
                    const SizedBox(height: 20),
                    TextButton(
                      onPressed: () => Navigator.of(dialogContext).pop(),
                      child: const Text('Cerrar'),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _DecisionRow extends StatelessWidget {
  const _DecisionRow({
    required this.color,
    required this.icon,
    required this.title,
    required this.message,
    required this.buttonLabel,
    required this.onPressed,
  });

  final Color color;
  final IconData icon;
  final String title;
  final String message;
  final String buttonLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        CircleAvatar(
          radius: 26,
          backgroundColor: Colors.transparent,
          child: Icon(icon, color: color, size: 42),
        ),
        const SizedBox(width: 18),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 10),
              Text(message),
            ],
          ),
        ),
        const SizedBox(width: 16),
        SizedBox(
          width: 140,
          child: ElevatedButton(
            onPressed: onPressed,
            style: ElevatedButton.styleFrom(
              backgroundColor: color,
              foregroundColor: Colors.black,
            ),
            child: Text(buttonLabel),
          ),
        ),
      ],
    );
  }
}

class _VersionPreviewCard extends StatelessWidget {
  const _VersionPreviewCard({required this.title, required this.content});

  final String title;
  final String content;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          Text(content),
        ],
      ),
    );
  }
}

class _GitDiffPreview extends StatelessWidget {
  const _GitDiffPreview({required this.oldContent, required this.newContent});

  final String oldContent;
  final String newContent;

  @override
  Widget build(BuildContext context) {
    final oldLines = oldContent.split('\n');
    final newLines = newContent.split('\n');

    final maxLength = oldLines.length > newLines.length
        ? oldLines.length
        : newLines.length;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: _DiffPanel(
            title: 'Versión anterior',
            lines: List.generate(maxLength, (index) {
              final oldLine = index < oldLines.length ? oldLines[index] : '';
              final newLine = index < newLines.length ? newLines[index] : '';
              final changed = oldLine != newLine;

              return _DiffLine(
                prefix: changed ? '-' : ' ',
                text: oldLine,
                backgroundColor: changed
                    ? AppColors.danger.withOpacity(0.12)
                    : null,
              );
            }),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _DiffPanel(
            title: 'Versión enviada a revisión',
            lines: List.generate(maxLength, (index) {
              final oldLine = index < oldLines.length ? oldLines[index] : '';
              final newLine = index < newLines.length ? newLines[index] : '';
              final changed = oldLine != newLine;

              return _DiffLine(
                prefix: changed ? '+' : ' ',
                text: newLine,
                backgroundColor: changed
                    ? AppColors.success.withOpacity(0.12)
                    : null,
              );
            }),
          ),
        ),
      ],
    );
  }
}

class _DiffPanel extends StatelessWidget {
  const _DiffPanel({
    required this.title,
    required this.lines,
  });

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
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: lines,
              ),
            ),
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
