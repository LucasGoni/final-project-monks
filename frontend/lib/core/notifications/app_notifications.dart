import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monk_doc/core/errors/app_error_mapper.dart';
import 'package:monk_doc/core/notifications/app_notification_controller.dart';

AppNotificationController _notifications(BuildContext context) {
  return ProviderScope.containerOf(
    context,
    listen: false,
  ).read(appNotificationProvider.notifier);
}

void showAppSuccess(BuildContext context, String message) {
  _notifications(context).showSuccess(message);
}

void showAppInfo(BuildContext context, String message) {
  _notifications(context).showInfo(message);
}

void showAppWarning(BuildContext context, String message) {
  _notifications(context).showWarning(message);
}

void showAppError(BuildContext context, Object error) {
  _notifications(
    context,
  ).showError(mapAppErrorMessage(error), title: mapAppErrorTitle(error));
}

void showAppErrorMessage(BuildContext context, String message) {
  _notifications(context).showError(message, title: 'Error');
}
