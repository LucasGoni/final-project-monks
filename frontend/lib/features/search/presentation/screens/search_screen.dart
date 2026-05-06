import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monk_doc/core/widgets/app_text_field.dart';
import 'package:monk_doc/core/widgets/async_state_widgets.dart';
import 'package:monk_doc/core/widgets/page_container.dart';
import 'package:monk_doc/shared/enums/ui_state_variant.dart';
import 'package:monk_doc/shared/providers/app_providers.dart';

/// Búsqueda documental con Firestore real
/// - Muestra los últimos 10 documentos
/// - Filtra en tiempo real al escribir
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({
    required this.variant,
    super.key,
  });

  final UiStateVariant variant;

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    // ✅ Base Firestore: últimos 10 documentos
    final baseResults = ref.watch(firestoreSearchBaseProvider);

    return PageContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          AppTextField(
            hintText: 'Buscar documentación...',
            onChanged: (value) {
              setState(() {
                _query = value.toLowerCase().trim();
              });
            },
          ),
          const SizedBox(height: 20),
          const Text('Resultados'),
          const SizedBox(height: 16),
          Expanded(
            child: baseResults.when(
              data: (items) {
                // ✅ Filtrado incremental en memoria
                final filtered = _query.isEmpty
                    ? items
                    : items
                        .where(
                          (item) => item.title
                              .toLowerCase()
                              .contains(_query),
                        )
                        .toList();

                if (filtered.isEmpty) {
                  return const EmptyStateView(
                    title: 'Sin resultados',
                    message: 'Probá con otra palabra clave.',
                  );
                }

                return ListView.separated(
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) =>
                      const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final result = filtered[index];

                    return Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: Theme.of(context).dividerColor,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            '▣ ${result.title}',
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge,
                          ),
                          const SizedBox(height: 12),
                          Text(result.location),
                        ],
                      ),
                    );
                  },
                );
              },
              loading: () => const LoadingStateView(),
              error: (_, __) => const ErrorStateView(
                message: 'No pudimos ejecutar la búsqueda.',
              ),
            ),
          ),
        ],
      ),
    );
  }
}