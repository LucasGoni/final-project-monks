import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:monk_doc/core/constants/app_breakpoints.dart';
import 'package:monk_doc/core/notifications/app_notifications.dart';
import 'package:monk_doc/core/router/app_route_names.dart';
import 'package:monk_doc/core/theme/app_colors.dart';
import 'package:monk_doc/core/utils/app_icon_resolver.dart';
import 'package:monk_doc/core/widgets/app_feedback.dart';
import 'package:monk_doc/shared/providers/app_providers.dart';

/// Contiene el layout principal autenticado con sidebar y top bar.
class AppShell extends StatelessWidget {
  const AppShell({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isDesktop =
        MediaQuery.sizeOf(context).width >= AppBreakpoints.desktop;
    final navigationItems = _buildNavigationItems();

    return Scaffold(
      drawer: isDesktop
          ? null
          : Drawer(child: _Sidebar(items: navigationItems)),
      body: Row(
        children: <Widget>[
          if (isDesktop)
            SizedBox(width: 260, child: _Sidebar(items: navigationItems)),
          Expanded(
            child: Column(
              children: <Widget>[
                _TopBar(isDesktop: isDesktop),
                Expanded(child: child),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Define la configuración navegable del sidebar.
  List<_NavigationItem> _buildNavigationItems() {
    return const <_NavigationItem>[
      _NavigationItem(
        title: 'Dashboard',
        routeName: AppRouteNames.dashboard,
        iconKey: 'document',
      ),
      _NavigationItem(
        title: 'Documentos',
        routeName: AppRouteNames.documentsExplorer,
        iconKey: 'folder',
      ),
      _NavigationItem(
        title: 'Búsqueda',
        routeName: AppRouteNames.search,
        iconKey: 'search',
      ),
      _NavigationItem(
        title: 'Revisión',
        routeName: AppRouteNames.reviewRequests,
        iconKey: 'review',
      ),
      _NavigationItem(
        title: 'Perfil',
        routeName: AppRouteNames.profile,
        iconKey: 'user',
      ),
      _NavigationItem(
        title: 'Roles',
        routeName: AppRouteNames.rolesPermissions,
        iconKey: 'user',
      ),
      _NavigationItem(
        title: 'Ajustes',
        routeName: AppRouteNames.settings,
        iconKey: 'settings',
      ),
    ];
  }
}

class _TopBar extends ConsumerWidget {
  const _TopBar({required this.isDesktop});

  final bool isDesktop;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final initials = ref.watch(
      appSessionProvider.select((state) => state.currentUser.initials),
    );

    return Container(
      height: 72,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: <Widget>[
          if (!isDesktop)
            IconButton(
              onPressed: () => Scaffold.of(context).openDrawer(),
              icon: const Icon(Icons.menu),
            ),
          const Text(
            'MonkDoc',
            style: TextStyle(
              color: AppColors.primary,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const Spacer(),
          IconButton(
            onPressed: () => showAppInfo(
              context,
              'No hay notificaciones nuevas en este MVP.',
            ),
            icon: const Icon(
              Icons.notifications_none,
              size: 18,
              color: Colors.amber,
            ),
          ),
          const SizedBox(width: 20),
          InkWell(
            onTap: () => context.goNamed(AppRouteNames.profile),
            child: Container(
              width: 42,
              height: 42,
              decoration: const BoxDecoration(
                color: AppColors.surfaceAlt,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(initials),
            ),
          ),
        ],
      ),
    );
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({required this.items});

  final List<_NavigationItem> items;

  @override
  Widget build(BuildContext context) {
    final currentName = GoRouterState.of(context).topRoute?.name;

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(right: BorderSide(color: AppColors.border)),
      ),
      padding: const EdgeInsets.fromLTRB(18, 26, 18, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text('MonkDoc', style: TextStyle(color: AppColors.heading)),
          const SizedBox(height: 24),
          const Text('Mi espacio'),
          const SizedBox(height: 14),
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: <Widget>[
                ...items.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _SidebarItem(
                      item: item,
                      selected: currentName == item.routeName,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          _SidebarItem(
            item: const _NavigationItem(
              title: 'Cerrar sesión',
              routeName: AppRouteNames.login,
              iconKey: 'logout',
            ),
            selected: false,
          ),
        ],
      ),
    );
  }
}

class _SidebarItem extends StatelessWidget {
  const _SidebarItem({required this.item, required this.selected});

  final _NavigationItem item;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: TextButton(
        onPressed: () {
          if (item.routeName == AppRouteNames.login) {
            showLogoutDialog(context);
            return;
          }

          context.goNamed(item.routeName);
        },
        style: TextButton.styleFrom(
          backgroundColor: selected
              ? AppColors.primary.withValues(alpha: 0.14)
              : Colors.transparent,
          foregroundColor: AppColors.heading,
          shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          alignment: Alignment.centerLeft,
        ),
        child: Row(
          children: <Widget>[
            Icon(resolveAppIcon(item.iconKey), size: 18, color: AppColors.body),
            const SizedBox(width: 12),
            Expanded(child: Text(item.title)),
          ],
        ),
      ),
    );
  }
}

class _NavigationItem {
  const _NavigationItem({
    required this.title,
    required this.routeName,
    required this.iconKey,
  });

  final String title;
  final String routeName;
  final String iconKey;
}
