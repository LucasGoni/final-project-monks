import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:monk_doc/core/router/app_route_names.dart';
import 'package:monk_doc/core/widgets/app_buttons.dart';
import 'package:monk_doc/core/widgets/app_feedback.dart';
import 'package:monk_doc/core/widgets/async_state_widgets.dart';
import 'package:monk_doc/core/widgets/breadcrumbs.dart';
import 'package:monk_doc/core/widgets/page_container.dart';
import 'package:monk_doc/shared/enums/ui_state_variant.dart';
import 'package:monk_doc/shared/models/document_detail.dart';
import 'package:monk_doc/shared/providers/app_providers.dart';

/// Muestra el detalle markdown de un documento.
class DocumentDetailScreen extends ConsumerWidget {
  const DocumentDetailScreen({
    required this.documentId,
    required this.variant,
    super.key,
  });

  final String documentId;
  final UiStateVariant variant;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final document = ref.watch(
      documentDetailProvider((id: documentId, variant: variant)),
    );

    return PageContainer(
      child: document.when(
        data: (item) => _DocumentView(document: item),
        error: (_, __) =>
            const ErrorStateView(message: 'No pudimos cargar el documento.'),
        loading: () => const LoadingStateView(),
      ),
    );
  }
}

class _DocumentView extends StatelessWidget {
  const _DocumentView({required this.document});

  final DocumentDetail document;

  @override
  Widget build(BuildContext context) {
    final container = ProviderScope.containerOf(context, listen: false);

    return ListView(
      children: <Widget>[
        Breadcrumbs(
          text: '${document.category} / ${document.title}',
        ),
        const SizedBox(height: 16),

        Text(
          document.title,
          style: Theme.of(context)
              .textTheme
              .displaySmall
              ?.copyWith(fontSize: 28),
        ),

        const SizedBox(height: 18),

        Row(
          children: <Widget>[
            SizedBox(
              width: 180,
              child: AppSecondaryButton(
                label: document.versionLabel,
                onPressed: () => context.goNamed(
                  AppRouteNames.versionsHistory,
                  pathParameters: <String, String>{
                    'documentId': document.id,
                  },
                ),
              ),
            ),
            const SizedBox(width: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Creado por ${document.createdBy}'),
                Text(
                  'Actualizado por ${document.updatedBy} · ${document.updatedAt}',
                ),
              ],
            ),
          ],
        ),

        const SizedBox(height: 20),

        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: <Widget>[
            SizedBox(
              width: 150,
              child: AppPrimaryButton(
                label: 'Editar',
                onPressed: () => context.goNamed(
                  AppRouteNames.documentEditor,
                  pathParameters: <String, String>{
                    'documentId': document.id,
                  },
                ),
              ),
            ),
            SizedBox(
              width: 180,
              child: AppSecondaryButton(
                label: 'Historial',
                onPressed: () => context.goNamed(
                  AppRouteNames.versionsHistory,
                  pathParameters: <String, String>{
                    'documentId': document.id,
                  },
                ),
              ),
            ),
            SizedBox(
              width: 200,
              child: AppSecondaryButton(
                label: 'Enviar a revisión',
                onPressed: () async {
                  await container
                      .read(appSessionProvider.notifier)
                      .sendDocumentToReview(document.id);

                  if (!context.mounted) return;

                  showAppSnackBar(
                    context,
                    'Documento enviado a revisión.',
                  );

                  context.goNamed(AppRouteNames.reviewRequests);
                },
              ),
            ),
          ],
        ),

        const SizedBox(height: 28),
        const Text('Contenido'),
        const SizedBox(height: 8),
        const Divider(thickness: 2),

        MarkdownBody(data: document.markdownContent),
      ],
    );
  }
}
