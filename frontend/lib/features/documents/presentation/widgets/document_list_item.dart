import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:monk_doc/core/router/app_route_names.dart';
import 'package:monk_doc/core/widgets/app_card.dart';
import 'package:monk_doc/shared/models/document_node.dart';

/// Renderiza una fila navegable del explorador o listados de documentos.
class DocumentListItem extends StatelessWidget {
  const DocumentListItem({required this.document, super.key});

  final DocumentNode document;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        if (!document.isFolder) {
          context.goNamed(
            AppRouteNames.documentDetail,
            pathParameters: <String, String>{'documentId': document.id},
          );
        }
      },
      child: AppCard(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('${document.isFolder ? '📁' : '▣'} ${document.name}'),
            const SizedBox(height: 8),
            Text(document.updatedLabel),
            if (!document.isFolder &&
                document.createdBy != null &&
                document.createdBy!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text('Creado por ${document.createdBy}'),
            ],
          ],
        ),
      ),
    );
  }
}
