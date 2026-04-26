import 'package:flutter/material.dart';

/// Aporta padding y ancho legible a las pantallas internas.
class PageContainer extends StatelessWidget {
  const PageContainer({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1240),
        child: Padding(padding: const EdgeInsets.all(24), child: child),
      ),
    );
  }
}
