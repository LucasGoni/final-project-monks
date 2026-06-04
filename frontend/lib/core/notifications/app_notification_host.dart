import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monk_doc/core/notifications/app_notification.dart';
import 'package:monk_doc/core/notifications/app_notification_controller.dart';
import 'package:monk_doc/core/theme/app_colors.dart';

class AppNotificationHost extends ConsumerWidget {
  const AppNotificationHost({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifications = ref.watch(appNotificationProvider);
    final availableWidth = MediaQuery.sizeOf(context).width - 32;
    final hostWidth = availableWidth < 240
        ? availableWidth
        : availableWidth.clamp(240.0, 380.0).toDouble();

    return Stack(
      children: <Widget>[
        child,
        Positioned(
          top: 16,
          right: 16,
          child: SafeArea(
            child: SizedBox(
              width: hostWidth,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: notifications
                    .map(
                      (notification) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _NotificationCard(notification: notification),
                      ),
                    )
                    .toList(),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _NotificationCard extends ConsumerWidget {
  const _NotificationCard({required this.notification});

  final AppNotification notification;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accent = _accentColor(notification.type);
    final icon = _icon(notification.type);
    final isError = notification.type == AppNotificationType.error;

    return Material(
      color: Colors.transparent,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: isError ? const Color(0xFF2A1116) : AppColors.surface,
          border: Border.all(color: isError ? AppColors.danger : AppColors.border),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: isError ? const Color(0xAA120407) : const Color(0x66000000),
              blurRadius: isError ? 22 : 18,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: isError ? 0.18 : 0.12),
                  border: Border.all(color: accent.withValues(alpha: 0.45)),
                ),
                child: Icon(icon, color: accent, size: 18),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    if (isError) ...[
                      Text(
                        notification.title ?? 'Error',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: AppColors.heading,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                    ],
                    Text(
                      notification.message,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: isError ? const Color(0xFFFFD4D6) : AppColors.heading,
                      ),
                    ),
                  ],
                ),
              ),
              if (notification.type == AppNotificationType.error) ...[
                const SizedBox(width: 12),
                Semantics(
                  label: 'Cerrar notificación',
                  button: true,
                  child: InkResponse(
                    onTap: () {
                      ref
                          .read(appNotificationProvider.notifier)
                          .dismiss(notification.id);
                    },
                    radius: 18,
                    child: Container(
                      width: 28,
                      height: 28,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.danger.withValues(alpha: 0.12),
                        border: Border.all(
                          color: AppColors.danger.withValues(alpha: 0.5),
                        ),
                      ),
                      child: const Icon(
                        Icons.close,
                        color: Color(0xFFFFD4D6),
                        size: 16,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

Color _accentColor(AppNotificationType type) {
  return switch (type) {
    AppNotificationType.success => AppColors.success,
    AppNotificationType.info => AppColors.primary,
    AppNotificationType.warning => AppColors.warning,
    AppNotificationType.error => AppColors.danger,
  };
}

IconData _icon(AppNotificationType type) {
  return switch (type) {
    AppNotificationType.success => Icons.check_circle_outline,
    AppNotificationType.info => Icons.info_outline,
    AppNotificationType.warning => Icons.warning_amber_rounded,
    AppNotificationType.error => Icons.error_outline,
  };
}
