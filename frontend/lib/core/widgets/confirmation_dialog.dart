import 'package:flutter/material.dart';
import 'package:monk_doc/core/widgets/app_buttons.dart';
import 'package:monk_doc/core/widgets/app_card.dart';

/// Abre un diálogo de confirmación simple y consistente.
Future<void> showConfirmationDialog({
  required BuildContext context,
  required String title,
  required String message,
  required String confirmLabel,
  required VoidCallback onConfirm,
}) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) {
      return Dialog(
        backgroundColor: Colors.transparent,
        child: AppCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(title, style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 16),
              Text(message),
              const SizedBox(height: 24),
              AppPrimaryButton(
                label: confirmLabel,
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                  onConfirm();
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
