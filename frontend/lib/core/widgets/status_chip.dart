import 'package:flutter/material.dart';
import 'package:monk_doc/core/theme/app_colors.dart';

/// Mapea estados de negocio a chips visuales consistentes.
class StatusChip extends StatelessWidget {
  const StatusChip(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    final lower = label.toLowerCase();
    final color = switch (lower) {
      'pendiente' => AppColors.warning,
      'aprobada' => AppColors.success,
      'enviada' => AppColors.primary,
      'borrador' => AppColors.body,
      'en revision' => AppColors.warning,
      'publicado' => AppColors.success,
      'rechazada' || 'rechazado' || 'rechazado · no publicado' => AppColors.danger,
      _ => AppColors.body,
    };

    final textColor = switch (lower) {
      'pendiente' => Colors.black,
      'rechazada' || 'rechazado' || 'rechazado · no publicado' => Colors.white,
      _ => AppColors.heading,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: textColor,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
