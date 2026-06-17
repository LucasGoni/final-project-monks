import 'package:flutter/material.dart';

/// Renderiza una línea de breadcrumbs simple.
class Breadcrumbs extends StatelessWidget {
  const Breadcrumbs({required this.text, super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: Theme.of(context).textTheme.bodyMedium,
    );
  }
}
