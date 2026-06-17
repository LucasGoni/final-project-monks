import 'package:flutter/material.dart';
import 'package:monk_doc/core/constants/app_breakpoints.dart';

/// Muestra encabezados de pantalla con acciones opcionales.
class PageHeader extends StatelessWidget {
  const PageHeader({
    required this.title,
    super.key,
    this.subtitle,
    this.action,
  });

  final String title;
  final String? subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < AppBreakpoints.tablet;
        final headerContent = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(title, style: Theme.of(context).textTheme.headlineMedium),
            if (subtitle != null) ...<Widget>[
              const SizedBox(height: 8),
              Text(subtitle!),
            ],
          ],
        );

        if (action == null) {
          return headerContent;
        }

        if (compact) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              headerContent,
              const SizedBox(height: 16),
              Align(alignment: Alignment.centerRight, child: action),
            ],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(child: headerContent),
            const SizedBox(width: 16),
            Flexible(
              child: Align(alignment: Alignment.topRight, child: action!),
            ),
          ],
        );
      },
    );
  }
}
