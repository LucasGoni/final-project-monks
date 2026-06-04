import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monk_doc/core/notifications/app_notification.dart';

final appNotificationProvider =
    NotifierProvider<AppNotificationController, List<AppNotification>>(
      AppNotificationController.new,
    );

class AppNotificationController extends Notifier<List<AppNotification>> {
  final Map<String, Timer> _timers = <String, Timer>{};
  int _nextId = 0;

  @override
  List<AppNotification> build() {
    ref.onDispose(() {
      for (final timer in _timers.values) {
        timer.cancel();
      }
      _timers.clear();
    });

    return const <AppNotification>[];
  }

  void showSuccess(String message) {
    _show(message: message, type: AppNotificationType.success);
  }

  void showInfo(String message) {
    _show(message: message, type: AppNotificationType.info);
  }

  void showWarning(String message) {
    _show(message: message, type: AppNotificationType.warning);
  }

  void showError(String message, {String? title}) {
    _show(message: message, type: AppNotificationType.error, title: title);
  }

  void dismiss(String id) {
    _timers.remove(id)?.cancel();
    state = state.where((notification) => notification.id != id).toList();
  }

  void _show({
    required String message,
    required AppNotificationType type,
    String? title,
  }) {
    final notification = AppNotification(
      id: 'notification-${_nextId++}',
      message: message,
      type: type,
      title: title,
    );

    final nextState = <AppNotification>[notification, ...state].take(3).toList();
    final removed = state.where(
      (current) => !nextState.any((next) => next.id == current.id),
    );

    for (final notification in removed) {
      _timers.remove(notification.id)?.cancel();
    }

    state = nextState;
    _timers[notification.id] = Timer(notification.duration, () {
      dismiss(notification.id);
    });
  }
}
