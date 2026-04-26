import 'package:flutter/material.dart';
import 'package:monk_doc/core/theme/app_colors.dart';

/// Envuelve contenido en una card oscura reutilizable.
class AppCard extends StatelessWidget {
  const AppCard({
    required this.child,
    super.key,
    this.padding = const EdgeInsets.all(24),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border),
      ),
      padding: padding,
      child: child,
    );
  }
}
