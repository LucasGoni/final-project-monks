import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monk_doc/core/widgets/app_text_field.dart';
import 'package:monk_doc/core/widgets/async_state_widgets.dart';
import 'package:monk_doc/core/widgets/page_container.dart';
import 'package:monk_doc/shared/enums/ui_state_variant.dart';
import 'package:monk_doc/shared/models/search_result_item.dart';
import 'package:monk_doc/shared/providers/app_providers.dart';

/// Muestra la búsqueda documental del sistema.
class SearchScreen extends ConsumerWidget {
  const SearchScreen({required this.variant, super.key});

  final UiStateVariant variant;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final results = ref.watch(searchResultsProvider(variant));

    return PageContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: const <Widget>[
              Expanded(
                child: AppTextField(hintText: 'Buscar documentación...'),
              ),
              SizedBox(width: 12),
              SizedBox(width: 72, child: AppTextField(hintText: '∨')),
            ],
          ),
          const SizedBox(height: 20),
          const Text('Resultados'),
          const SizedBox(height: 16),
          Expanded(child: _ResultsList(value: results)),
        ],
      ),
    );
  }
}

class _ResultsList extends StatelessWidget {
  const _ResultsList({required this.value});

  final AsyncValue<List<SearchResultItem>> value;

  @override
  Widget build(BuildContext context) {
    return value.when(
      data: (items) {
        if (items.isEmpty) {
          return const EmptyStateView(
            title: 'Sin resultados',
            message: 'Probá con otra palabra clave.',
          );
        }

        return ListView.separated(
          itemCount: items.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final result = items[index];
            return Container(
              decoration: BoxDecoration(
                border: Border.all(color: Theme.of(context).dividerColor),
              ),
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    '▣ ${result.title}',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  Text(result.location),
                ],
              ),
            );
          },
        );
      },
      error: (error, stackTrace) =>
          const ErrorStateView(message: 'No pudimos ejecutar la búsqueda.'),
      loading: () => const LoadingStateView(),
    );
  }
}
