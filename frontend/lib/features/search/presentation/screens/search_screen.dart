import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:monk_doc/core/widgets/app_text_field.dart';
import 'package:monk_doc/core/widgets/async_state_widgets.dart';
import 'package:monk_doc/core/widgets/page_container.dart';

import 'package:monk_doc/shared/models/search_result_item.dart';
import 'package:monk_doc/shared/providers/app_providers.dart' as providers;

/// 🔍 Búsqueda documental
/// ✅ PRIORIDAD: Firestore real
/// ❌ Sin mocks
/// ❌ Sin variant
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final AsyncValue<List<SearchResultItem>> results =
        ref.watch(providers.firestoreSearchProvider(_query));

    return PageContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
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
            child: results.when(
              loading: () => const LoadingStateView(),
              error: (_, _) => const ErrorStateView(
                message: 'No pudimos ejecutar la búsqueda.',
              ),
              data: (items) {
                if (items.isEmpty) {
                  return const EmptyStateView(
                    title: 'Sin resultados',
                    message: 'Probá con otra palabra clave.',
                    child: true,//____________________________________________________________________________
                  );
                }

                return ListView.separated(
                  itemCount: items.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final result = items[index];
                    return Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: Theme.of(context).dividerColor,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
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
            ),
          ),
        ],
      ),
    );
  }
}