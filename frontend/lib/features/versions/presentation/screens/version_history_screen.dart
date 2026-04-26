import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:monk_doc/core/router/app_route_names.dart';
import 'package:monk_doc/core/widgets/async_state_widgets.dart';
import 'package:monk_doc/core/widgets/breadcrumbs.dart';
import 'package:monk_doc/core/widgets/page_container.dart';
import 'package:monk_doc/shared/enums/ui_state_variant.dart';
import 'package:monk_doc/shared/models/document_version.dart';
import 'package:monk_doc/shared/providers/app_providers.dart';

/// Muestra el historial de versiones de un documento.
class VersionHistoryScreen extends ConsumerWidget {
  const VersionHistoryScreen({
    required this.documentId,
    required this.variant,
    super.key,
  });

  final String documentId;
  final UiStateVariant variant;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final versions = ref.watch(
      versionsProvider((id: documentId, variant: variant)),
    );

    return PageContainer(
      child: versions.when(
        data: (items) => _HistoryView(documentId: documentId, versions: items),
        error: (error, stackTrace) =>
            const ErrorStateView(message: 'No pudimos cargar las versiones.'),
        loading: () => const LoadingStateView(),
      ),
    );
  }
}

class _HistoryView extends StatelessWidget {
  const _HistoryView({required this.documentId, required this.versions});

  final String documentId;
  final List<DocumentVersion> versions;

  @override
  Widget build(BuildContext context) {
    if (versions.isEmpty) {
      return const EmptyStateView(
        title: 'Sin versiones',
        message: 'Todavía no hay historial para este documento.',
      );
    }

    return ListView(
      children: <Widget>[
        const Breadcrumbs(
          text: 'Documentación › Guías › Guía de Implementación GA4.md',
        ),
        const SizedBox(height: 16),
        Text(
          'Historial de versiones',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 20),
        ...versions.map(
          (version) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: InkWell(
              onTap: () => context.goNamed(
                AppRouteNames.versionsCompare,
                pathParameters: <String, String>{'documentId': documentId},
                queryParameters: <String, String>{
                  'left': 'v4',
                  'right': version.id,
                },
              ),
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(color: Theme.of(context).dividerColor),
                ),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      '${version.versionLabel}${version.isCurrent ? ' (actual)' : ''}',
                    ),
                    const SizedBox(height: 8),
                    Text('${version.author} • ${version.createdAtLabel}'),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
