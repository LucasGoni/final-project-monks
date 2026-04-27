import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monk_doc/core/widgets/app_buttons.dart';
import 'package:monk_doc/core/widgets/app_feedback.dart';
import 'package:monk_doc/core/widgets/async_state_widgets.dart';
import 'package:monk_doc/core/widgets/page_container.dart';
import 'package:monk_doc/shared/enums/ui_state_variant.dart';
import 'package:monk_doc/shared/models/app_user.dart';
import 'package:monk_doc/shared/providers/app_providers.dart';

/// Muestra la información principal del usuario actual.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({required this.variant, super.key});

  final UiStateVariant variant;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider(variant));

    return PageContainer(
      child: profile.when(
        data: (user) => _ProfileView(user: user),
        error: (error, stackTrace) =>
            const ErrorStateView(message: 'No pudimos cargar el perfil.'),
        loading: () => const LoadingStateView(),
      ),
    );
  }
}

class _ProfileView extends ConsumerWidget {
  const _ProfileView({required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListView(
      children: <Widget>[
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            CircleAvatar(radius: 28, child: Text(user.initials)),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    user.fullName,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(user.email),
                ],
              ),
            ),
            SizedBox(
              width: 170,
              child: AppSecondaryButton(
                label: 'Editar perfil',
                onPressed: () => _showEditProfileDialog(context, ref, user),
              ),
            ),
          ],
        ),
        const SizedBox(height: 28),
        _ProfileRow(label: 'Nombre completo', value: user.fullName),
        _ProfileRow(label: 'Correo electrónico', value: user.email),
        _ProfileRow(label: 'Rol', value: user.role),
        _ProfileRow(label: 'Miembro desde', value: user.memberSince),
      ],
    );
  }

  /// Permite editar nombre y correo persistiendo el estado global de la app.
  Future<void> _showEditProfileDialog(
    BuildContext context,
    WidgetRef ref,
    AppUser user,
  ) {
    final nameController = TextEditingController(text: user.fullName);
    final emailController = TextEditingController(text: user.email);

    return showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            width: 480,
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
                TextField(
                  controller: emailController,
                  decoration: const InputDecoration(
                    hintText: 'Correo electrónico',
                  ),
                ),
                const SizedBox(height: 24),
                AppPrimaryButton(
                  label: 'Guardar cambios',
                  onPressed: () async {
                    await ref
                        .read(appSessionProvider.notifier)
                        .updateProfile(
                          fullName: nameController.text,
                          email: emailController.text,
                        );
                    if (!context.mounted) {
                      return;
                    }
                    Navigator.of(dialogContext).pop();
                    showAppSnackBar(context, 'Perfil actualizado.');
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
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Row(
        children: <Widget>[
          SizedBox(width: 220, child: Text(label)),
          Expanded(
            child: Text(value, style: Theme.of(context).textTheme.titleLarge),
          ),
        ],
      ),
    );
  }
}
