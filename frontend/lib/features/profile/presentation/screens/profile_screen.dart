import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monk_doc/core/constants/app_breakpoints.dart';
import 'package:monk_doc/core/notifications/app_notifications.dart';
import 'package:monk_doc/core/widgets/app_buttons.dart';
import 'package:monk_doc/core/widgets/async_state_widgets.dart';
import 'package:monk_doc/core/widgets/page_container.dart';
import 'package:monk_doc/shared/models/user_role.dart';
import 'package:monk_doc/shared/models/app_user.dart';
import 'package:monk_doc/shared/providers/app_providers.dart';

/// Muestra la informaciÃ³n principal del usuario actual.
/// âœ… Datos reales desde Firestore (/users)
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(appSessionProvider);
    final user = session.currentUser;

    /// âœ… CondiciÃ³n CORRECTA de loading
    /// - No autenticado
    /// - Usuario todavÃ­a es el mock
    if (!session.isAuthenticated || user.id.isEmpty || user.id == 'mock') {
      return const PageContainer(child: LoadingStateView());
    }

    return PageContainer(child: _ProfileView(user: user));
  }
}

class _ProfileView extends ConsumerWidget {
  const _ProfileView({required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < AppBreakpoints.tablet;

        return ListView(
          children: <Widget>[
            if (compact)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  CircleAvatar(
                    radius: 28,
                    child: Text(
                      user.initials.isNotEmpty
                          ? user.initials
                          : _fallbackInitial(user.fullName),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    user.fullName.isNotEmpty ? user.fullName : 'â€”',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(user.email.isNotEmpty ? user.email : 'â€”'),
                  const SizedBox(height: 16),
                  AppSecondaryButton(
                    label: 'Editar perfil',
                    onPressed: () => _showEditProfileDialog(context, ref, user),
                  ),
                ],
              )
            else
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  CircleAvatar(
                    radius: 28,
                    child: Text(
                      user.initials.isNotEmpty
                          ? user.initials
                          : _fallbackInitial(user.fullName),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          user.fullName.isNotEmpty ? user.fullName : 'â€”',
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        const SizedBox(height: 8),
                        Text(user.email.isNotEmpty ? user.email : 'â€”'),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: 170,
                    child: AppSecondaryButton(
                      label: 'Editar perfil',
                      onPressed: () =>
                          _showEditProfileDialog(context, ref, user),
                    ),
                  ),
                ],
              ),
            const SizedBox(height: 28),
            _ProfileRow(
              label: 'Nombre completo',
              value: user.fullName.isNotEmpty ? user.fullName : 'â€”',
            ),
            _ProfileRow(
              label: 'Correo electrÃ³nico',
              value: user.email.isNotEmpty ? user.email : 'â€”',
            ),
            _ProfileRow(
              label: 'Rol',
              value:
                  user.role.asUserRole?.label ??
                  (user.role.isNotEmpty ? user.role : 'â€”'),
            ),
            _ProfileRow(
              label: 'Miembro desde',
              value: user.memberSince.isNotEmpty ? user.memberSince : 'â€”',
            ),
          ],
        );
      },
    );
  }

  String _fallbackInitial(String name) {
    if (name.trim().isEmpty) return '';
    return name.trim()[0].toUpperCase();
  }

  /// Editar perfil (estado local)
  Future<void> _showEditProfileDialog(
    BuildContext context,
    WidgetRef ref,
    AppUser user,
  ) {
    final nameController = TextEditingController(text: user.fullName);

    return showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.transparent,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                border: Border.all(color: Theme.of(context).dividerColor),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Editar perfil',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 18),
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      hintText: 'Nombre completo',
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Correo electrÃ³nico: ${user.email.isNotEmpty ? user.email : 'â€”'}',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 24),
                  AppPrimaryButton(
                    label: 'Guardar cambios',
                    onPressed: () async {
                      try {
                        await ref
                            .read(appSessionProvider.notifier)
                            .updateProfile(fullName: nameController.text);
                      } catch (error) {
                        if (!dialogContext.mounted) return;
                        showAppError(dialogContext, error);
                        return;
                      }

                      if (!context.mounted) return;
                      Navigator.of(dialogContext).pop();
                      showAppSuccess(context, 'Perfil actualizado.');
                    },
                  ),
                  const SizedBox(height: 12),
                  AppSecondaryButton(
                    label: 'Cancelar',
                    onPressed: () => Navigator.of(dialogContext).pop(),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ProfileRow extends StatelessWidget {
  const _ProfileRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < AppBreakpoints.tablet;

        return Padding(
          padding: const EdgeInsets.only(bottom: 24),
          child: compact
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(label),
                    const SizedBox(height: 8),
                    Text(value, style: Theme.of(context).textTheme.titleLarge),
                  ],
                )
              : Row(
                  children: <Widget>[
                    SizedBox(width: 220, child: Text(label)),
                    Expanded(
                      child: Text(
                        value,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                  ],
                ),
        );
      },
    );
  }
}
