import 'package:flutter/material.dart';

/// Aporta padding a las pantallas internas.
class PageContainer extends StatelessWidget {
  const PageContainer({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: Padding(padding: const EdgeInsets.all(24), child: child),
    );
  }
}
