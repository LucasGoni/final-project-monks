import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monk_doc/core/widgets/app_buttons.dart';
import 'package:monk_doc/core/widgets/app_feedback.dart';
import 'package:monk_doc/core/widgets/async_state_widgets.dart';
import 'package:monk_doc/core/widgets/page_container.dart';
import 'package:monk_doc/core/widgets/page_header.dart';
import 'package:monk_doc/shared/enums/ui_state_variant.dart';
import 'package:monk_doc/shared/models/role_permission.dart';
import 'package:monk_doc/shared/providers/app_providers.dart';

/// Muestra la administración de roles y permisos.
class RolesPermissionsScreen extends ConsumerWidget {
  const RolesPermissionsScreen({required this.variant, super.key});

  final UiStateVariant variant;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final roles = ref.watch(rolesProvider(variant));

    return PageContainer(
      child: roles.when(
        data: (items) => ListView(
          children: <Widget>[
            PageHeader(
              title: 'Roles y permisos',
              action: SizedBox(
                width: 140,
                child: AppPrimaryButton(
                  label: '+ Nuevo rol',
                  onPressed: () => showInfoDialog(
                    context: context,
                    title: 'Nuevo rol',
                    message:
                        'El alta de roles queda simulada en este MVP hasta integrar backend.',
                  ),
                ),
              ),
              titleWidget: Row(
                mainAxisSize: MainAxisSize.min,
                children: const [Text('Roles y permisos')],
              ),
            ),
            const SizedBox(height: 20),
            if (items.isEmpty)
              const EmptyStateView(
                title: 'Sin roles',
                message: 'Todavía no hay roles configurados.',
                child: true,//____________________________________________________________________________
              )
            else
              ...items.map(_RoleCard.new),
          ],
        ),
        error: (error, stackTrace) =>
            const ErrorStateView(message: 'No pudimos cargar los roles.'),
        loading: () => const LoadingStateView(),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  const _RoleCard(this.role);

  final RolePermission role;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        decoration: BoxDecoration(
          border: Border.all(color: Theme.of(context).dividerColor),
        ),
        padding: const EdgeInsets.all(22),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    role.name,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(role.description),
                ],
              ),
            ),
            Text('${role.usersCountLabel} ›'),
          ],
        ),
      ),
    );
  }
}
