import 'package:flutter/material.dart';
import 'package:monk_doc/core/utils/app_icon_resolver.dart';
import 'package:monk_doc/core/widgets/app_card.dart';
import 'package:monk_doc/shared/models/dashboard_item.dart';

/// Renderiza una tarjeta de acción rápida del dashboard.
class DashboardActionCard extends StatelessWidget {
  const DashboardActionCard({
    required this.item,
    required this.onTap,
    super.key,
  });

  final DashboardItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: AppCard(
        child: Row(
          children: <Widget>[
            Icon(resolveAppIcon(item.iconKey)),
            const SizedBox(width: 18),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    item.title,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  
Text(
  item.description,
  style: Theme.of(context).textTheme.bodySmall?.copyWith(),
),

                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
