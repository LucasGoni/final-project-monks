import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:monk_doc/core/router/app_route_names.dart';
import 'package:monk_doc/core/widgets/async_state_widgets.dart';
import 'package:monk_doc/core/widgets/page_container.dart';
import 'package:monk_doc/core/widgets/status_chip.dart';
import 'package:monk_doc/shared/enums/ui_state_variant.dart';
import 'package:monk_doc/shared/models/review_request.dart';
import 'package:monk_doc/shared/providers/firestore_provider.dart';

/// Muestra las solicitudes de revisión agrupadas por estado.
class ReviewRequestsScreen extends ConsumerWidget {
  const ReviewRequestsScreen({required this.variant, super.key});

  final UiStateVariant variant;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = ref.watch(pendingReviewProvider(variant));
    final approved = ref.watch(approvedReviewProvider(variant));
    final rejected = ref.watch(rejectedReviewProvider(variant));

    return DefaultTabController(
      length: 3,
      child: PageContainer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Solicitudes de revisión',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 20),
            const TabBar(
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              tabs: <Widget>[
                Tab(text: 'Pendientes'),
                Tab(text: 'Aprobadas'),
                Tab(text: 'Rechazadas'),
              ],
            ),
            const SizedBox(height: 18),
            Expanded(
              child: TabBarView(
                children: <Widget>[
                  _ReviewList(value: pending),
                  _ReviewList(value: approved),
                  _ReviewList(value: rejected),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReviewList extends StatefulWidget {
  const _ReviewList({required this.value});

  final AsyncValue<List<ReviewRequest>> value;

  @override
  State<_ReviewList> createState() => _ReviewListState();
}

class _ReviewListState extends State<_ReviewList> {
  static const int _pageSize = 5;
  int _visibleCount = _pageSize;

  @override
  Widget build(BuildContext context) {
    return widget.value.when(
      data: (items) {
        if (items.isEmpty) {
          return const EmptyStateView(
            title: 'Sin revisiones',
            message: 'No hay solicitudes para este estado.',
          );
        }

        final visibleItems = items.take(_visibleCount).toList();
        final hasMoreItems = _visibleCount < items.length;

        return ListView.separated(
          itemCount: visibleItems.length + (hasMoreItems ? 1 : 0),
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            if (index == visibleItems.length) {
              return Align(
                alignment: Alignment.center,
                child: SizedBox(
                  width: 180,
                  child: ElevatedButton(
                    onPressed: () {
                      setState(() {
                        _visibleCount += _pageSize;
                      });
                    },
                    child: Text(
                      'Ver más (${items.length - visibleItems.length})',
                    ),
                  ),
                ),
              );
            }

            final review = visibleItems[index];

            return InkWell(
              onTap: () => context.goNamed(
                AppRouteNames.reviewDetail,
                pathParameters: <String, String>{'reviewId': review.id},
              ),
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(color: Theme.of(context).dividerColor),
                ),
                padding: const EdgeInsets.all(24),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            review.documentName,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 10),
                          Text('Solicitada por ${review.requestedBy}'),
                          const SizedBox(height: 6),
                          Text(review.timeLabel),
                        ],
                      ),
                    ),
                    StatusChip(review.status),
                  ],
                ),
              ),
            );
          },
        );
      },
      error: (error, stackTrace) =>
          const ErrorStateView(message: 'No pudimos cargar las revisiones.'),
      loading: () => const LoadingStateView(),
    );
  }
}
