import 'dart:async';

import 'package:monk_doc/shared/enums/ui_state_variant.dart';

/// Resuelve un mock asíncrono para representar success, loading, empty y error.
Future<T> resolveMockState<T>({
  required UiStateVariant variant,
  required FutureOr<T> Function() success,
  required FutureOr<T> Function() empty,
  Duration delay = const Duration(milliseconds: 600),
}) async {
  if (variant == UiStateVariant.loading) {
    await Future<void>.delayed(delay);
    return success();
  }

  if (variant == UiStateVariant.error) {
    throw Exception('No se pudo cargar la información.');
  }

  if (variant == UiStateVariant.empty) {
    return empty();
  }

  return success();
}
