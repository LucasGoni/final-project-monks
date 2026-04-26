import 'package:flutter/material.dart';
import 'package:monk_doc/core/theme/app_colors.dart';
import 'package:monk_doc/core/widgets/app_card.dart';

/// Envuelve las pantallas de autenticación con el layout visual compartido.
class AuthShell extends StatelessWidget {
  const AuthShell({required this.child, super.key, this.centerContent = false});

  final Widget child;
  final bool centerContent;

  @override
  Widget build(BuildContext context) {
    final content = AppCard(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: child,
      ),
    );

    return Scaffold(
      body: Container(
        width: double.infinity,
        color: AppColors.background,
        padding: const EdgeInsets.all(24),
        child: centerContent
            ? Center(child: content)
            : Align(alignment: Alignment.center, child: content),
      ),
    );
  }
}
