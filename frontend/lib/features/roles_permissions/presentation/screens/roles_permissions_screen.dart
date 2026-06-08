import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monk_doc/core/notifications/app_notifications.dart';
import 'package:monk_doc/core/widgets/async_state_widgets.dart';
import 'package:monk_doc/core/widgets/page_container.dart';
import 'package:monk_doc/core/widgets/page_header.dart';
import 'package:monk_doc/shared/enums/ui_state_variant.dart';
import 'package:monk_doc/shared/models/app_user.dart';
import 'package:monk_doc/shared/models/user_role.dart';
import 'package:monk_doc/shared/providers/app_providers.dart';

class RolesPermissionsScreen extends ConsumerWidget {
  const RolesPermissionsScreen({required this.variant, super.key});

  final UiStateVariant variant;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(appSessionProvider);
    final role = session.currentUser.role.asUserRole;

    if (!session.isAuthenticated || role == null) {
      return const PageContainer(child: LoadingStateView());
    }

    return PageContainer(
      child: ListView(
        children: <Widget>[
          const PageHeader(title: 'Gestionar roles de usuarios'),
          const SizedBox(height: 20),
          if (role != UserRole.admin)
            const ErrorStateView(
              message: 'Solo un administrador puede acceder a esta pantalla.',
            )
          else
            _UsersRoleTable(variant: variant),
        ],
      ),
    );
  }
}

class _UsersRoleTable extends ConsumerWidget {
  const _UsersRoleTable({required this.variant});

  final UiStateVariant variant;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usersAsync = ref.watch(usersProvider);

    return usersAsync.when(
      data: (users) {
        if (users.isEmpty) {
          return const EmptyStateView(
            title: 'Sin usuarios',
            message: 'Todavia no hay usuarios cargados en Firestore.',
          );
        }

        return Column(
          children: users
              .map(
                (user) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _UserRoleCard(user: user),
                ),
              )
              .toList(),
        );
      },
      error: (error, stackTrace) {
        debugPrint('Error al cargar usuarios: $error');
        debugPrintStack(stackTrace: stackTrace);
        return const ErrorStateView(
          message: 'No pudimos cargar los usuarios.',
        );
      },
      loading: () => const LoadingStateView(),
    );
  }
}

class _UserRoleCard extends ConsumerStatefulWidget {
  const _UserRoleCard({required this.user});

  final AppUser user;

  @override
  ConsumerState<_UserRoleCard> createState() => _UserRoleCardState();
}

class _UserRoleCardState extends ConsumerState<_UserRoleCard> {
  late UserRole _selectedRole;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _selectedRole = widget.user.role.asUserRole ?? UserRole.lector;
  }

  @override
  void didUpdateWidget(covariant _UserRoleCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextRole = widget.user.role.asUserRole ?? UserRole.lector;
    if (!_isSaving && nextRole != _selectedRole) {
      _selectedRole = nextRole;
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentRole = widget.user.role.asUserRole;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            widget.user.fullName.isNotEmpty
                ? widget.user.fullName
                : 'Sin nombre',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 6),
          Text(widget.user.email.isNotEmpty ? widget.user.email : 'Sin email'),
          const SizedBox(height: 14),
          Wrap(
            spacing: 16,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              SizedBox(
                width: 220,
                child: DropdownButtonFormField<UserRole>(
                  initialValue: _selectedRole,
                  decoration: const InputDecoration(
                    labelText: 'Rol',
                    border: OutlineInputBorder(),
                  ),
                  items: UserRole.assignableRoles
                      .map(
                        (role) => DropdownMenuItem<UserRole>(
                          value: role,
                          child: Text(role.label),
                        ),
                      )
                      .toList(),
                  onChanged: _isSaving
                      ? null
                      : (value) {
                          if (value == null) return;
                          setState(() {
                            _selectedRole = value;
                          });
                        },
                ),
              ),
              SizedBox(
                width: 170,
                child: FilledButton(
                  onPressed: _isSaving || currentRole == _selectedRole
                      ? null
                      : _saveRole,
                  child: Text(_isSaving ? 'Guardando...' : 'Guardar rol'),
                ),
              ),
              Text('Actual: ${currentRole?.label ?? widget.user.role}'),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _saveRole() async {
    setState(() {
      _isSaving = true;
    });

    try {
      await ref
          .read(appSessionProvider.notifier)
          .assignUserRole(userId: widget.user.id, role: _selectedRole);

      if (!mounted) return;
      showAppSuccess(context, 'Rol actualizado correctamente.');
    } catch (error, stackTrace) {
      debugPrint('Error al actualizar rol para ${widget.user.id}: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (!mounted) return;
      setState(() {
        _selectedRole = widget.user.role.asUserRole ?? UserRole.lector;
      });
      showAppErrorMessage(
        context,
        'No pudimos actualizar el rol. Verifica permisos y Cloud Functions.',
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }
}
