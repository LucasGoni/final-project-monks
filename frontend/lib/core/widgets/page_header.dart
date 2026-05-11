import 'package:flutter/material.dart';

/// Muestra encabezados de pantalla con acciones opcionales.
class PageHeader extends StatelessWidget {
  const PageHeader({
     this.title,
    super.key,
    this.subtitle,
    this.action, IconButton? leading, 
     Row? titleWidget,
  });

  final String? title;
  final String? subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(title!, style: Theme.of(context).textTheme.headlineMedium),
              if (subtitle != null) ...<Widget>[
                const SizedBox(height: 8),
                Text(subtitle!),
              ],
            ],
          ),
        ),
        action ?? const SizedBox.shrink(),
      ],
    );
  }
}
