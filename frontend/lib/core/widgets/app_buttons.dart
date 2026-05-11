import 'package:flutter/material.dart';
import 'package:monk_doc/core/theme/app_colors.dart';

/// Construye el botón principal con el estilo base de MonkDoc.
class AppPrimaryButton extends StatelessWidget {
  const AppPrimaryButton({
    required this.label,
    required this.onPressed,
    super.key,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final child = ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.heading,
        disabledBackgroundColor: AppColors.surfaceAlt,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      ),
      child: Text(label),
    );

    return expand ? SizedBox(width: double.infinity, child: child) : child;
  }
}

/// Construye el botón secundario con borde oscuro.
class AppSecondaryButton extends StatelessWidget {
  const AppSecondaryButton({
    required this.label,
    required this.onPressed,
    super.key,
    this.expand = true,
    this.isDestructive = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool expand;
  final bool isDestructive;

  @override
  Widget build(BuildContext context) {
    final child = OutlinedButton(
      onPressed: onPressed,
      style: ButtonStyle(
        // ✅ FUERZA COLORES
        foregroundColor: WidgetStateProperty.all(
          isDestructive ? Colors.red : AppColors.heading,
        ),

        // ✅ FUERZA BORDE
        side: WidgetStateProperty.all(
          BorderSide(
            color: isDestructive ? Colors.red : AppColors.border,
            width: 1,
          ),
        ),

        // ✅ FUERZA RECTÁNGULO (MATA EL STADIUM)
        shape: WidgetStateProperty.all(
          const RoundedRectangleBorder(
            borderRadius: BorderRadius.zero,
          ),
        ),

        // ✅ FUERZA TAMAÑO (CLAVE PARA QUE NO SE “PILL”)
        padding: WidgetStateProperty.all(
          const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        ),

        minimumSize: WidgetStateProperty.all(
          const Size(0, 48),
        ),

        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      child: Text(label),
    );

    return expand
        ? SizedBox(width: double.infinity, child: child)
        : child;
  }
}
