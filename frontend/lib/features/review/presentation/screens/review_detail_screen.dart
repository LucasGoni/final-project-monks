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
import 'package:monk_doc/shared/providers/app_providers.dart' show AppSessionController;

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
        error: (_, __) =>
            const ErrorStateView(message: 'No pudimos cargar la revisión.'),
        loading: () => const LoadingStateView(),
      ),
    );
  }
}

class _ReviewDetailView extends StatelessWidget {
  const _ReviewDetailView({required this.review});

  final ReviewRequest review;

  bool get _isPlaceholder => review.id == 'empty';

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        Text(
          'Revisar documento',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 18),

        if (!_isPlaceholder)
          Align(
            alignment: Alignment.centerRight,
            child: SizedBox(
              width: 220,
              child: AppPrimaryButton(
                label: 'Aprobar / Rechazar',
                onPressed: () => _showDecisionModal(context),
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _showDecisionModal(BuildContext context) {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return Consumer(
          builder: (_, ref, __) {
            // ✅ CAST EXPLÍCITO → NO vuelve a romper
            final controller = ref
                .read(appSessionProvider.notifier);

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
                      message:
                          'El documento será marcado como aprobado.',
                      buttonLabel: 'Aprobar',
                      onPressed: () async {
                        await controller.approveReview(review.id);

                        if (!context.mounted) return;
                        Navigator.of(dialogContext).pop();
                        showAppSnackBar(
                          context,
                          'Documento aprobado.',
                        );
                      },
                    ),
                    const SizedBox(height: 24),
                    _DecisionRow(
                      color: AppColors.danger,
                      icon: Icons.close,
                      title: 'Rechazar documento',
                      message:
                          'El documento será devuelto al autor.',
                      buttonLabel: 'Rechazar',
                      onPressed: () async {
                        await controller.rejectReview(review.id);

                        if (!context.mounted) return;
                        Navigator.of(dialogContext).pop();
                        showAppSnackBar(
                          context,
                          'Documento rechazado.',
                        );
                      },
                    ),
                    const SizedBox(height: 20),
                    TextButton(
                      onPressed: () =>
                          Navigator.of(dialogContext).pop(),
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
              Text(
                title,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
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