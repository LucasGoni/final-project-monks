enum AppNotificationType { success, info, warning, error }

class AppNotification {
  const AppNotification({
    required this.id,
    required this.message,
    required this.type,
    this.title,
  });

  final String id;
  final String message;
  final AppNotificationType type;
  final String? title;

  Duration get duration {
    return switch (type) {
      AppNotificationType.success => const Duration(seconds: 3),
      AppNotificationType.info => const Duration(seconds: 5),
      AppNotificationType.warning => const Duration(seconds: 5),
      AppNotificationType.error => const Duration(seconds: 6),
    };
  }
}
