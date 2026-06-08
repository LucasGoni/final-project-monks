import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:monk_doc/core/notifications/app_notifications.dart';
import 'package:monk_doc/core/router/app_route_names.dart';
import 'package:monk_doc/core/widgets/app_buttons.dart';
import 'package:monk_doc/core/theme/app_colors.dart';
import 'package:monk_doc/core/widgets/app_feedback.dart';
import 'package:monk_doc/core/widgets/async_state_widgets.dart';
import 'package:monk_doc/core/widgets/page_container.dart';
import 'package:monk_doc/shared/enums/ui_state_variant.dart';
import 'package:monk_doc/shared/models/settings_item.dart';
import 'package:monk_doc/shared/providers/app_providers.dart';
import 'package:monk_doc/shared/models/user_role.dart';

/// Muestra la lista de ajustes disponibles del usuario.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({required this.variant, super.key});

  final UiStateVariant variant;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsItemsProvider(variant));

    return PageContainer(
      child: settings.when(
        data: (items) => ListView(
          children: <Widget>[
            Text('Ajustes', style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 24),
            Text(
              'Accesos rápidos',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                AppSecondaryButton(
                  label: 'Perfil',
                  onPressed: () => context.goNamed(AppRouteNames.profile),
                ),
                if (ref.watch(appSessionProvider).currentUser.role.isAdminRole) ...[
                  const SizedBox(height: 12),
                  AppSecondaryButton(
                    label: 'Roles',
                    onPressed: () =>
                        context.goNamed(AppRouteNames.rolesPermissions),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 24),
            ...items.map((item) => _SettingsTile(item)),
            const SizedBox(height: 24),
            TextButton(
              onPressed: () => showLogoutDialog(context),
              child: const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Cerrar sesión',
                  style: TextStyle(
                    color: AppColors.danger,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
        error: (error, stackTrace) =>
            const ErrorStateView(message: 'No pudimos cargar los ajustes.'),
        loading: () => const LoadingStateView(),
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile(this.item);

  final SettingsItem item;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () => _handleTap(context),
        child: Container(
          decoration: BoxDecoration(
            border: Border.all(color: Theme.of(context).dividerColor),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
          child: Row(
            children: <Widget>[
              Text(item.leadingLabel),
              const SizedBox(width: 12),
              Expanded(child: Text(item.title)),
              Text(item.trailingText ?? '›'),
            ],
          ),
        ),
      ),
    );
  }

  /// Resuelve la acción de cada item de ajustes.
  void _handleTap(BuildContext context) {
    switch (item.id) {
      case 'profile':
        context.goNamed(AppRouteNames.profile);
      case 'notifications':
        showInfoDialog(
          context: context,
          title: 'Notificaciones',
          message: 'No hay nuevas notificaciones configuradas en este MVP.',
        );
      case 'security':
        showInfoDialog(
          context: context,
          title: 'Seguridad',
          message:
              'La gestión real de seguridad llegará cuando integremos autenticación backend.',
        );
      case 'appearance':
        showAppInfo(context, 'El tema oscuro ya está activo.');
      case 'about':
        showInfoDialog(
          context: context,
          title: 'Acerca de MonkDoc',
          message:
              'MonkDoc es una plataforma interna de documentación estilo wiki simplificada.',
        );
    }
  }
}
