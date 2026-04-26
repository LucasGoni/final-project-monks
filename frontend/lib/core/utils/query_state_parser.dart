import 'package:monk_doc/shared/enums/ui_state_variant.dart';

/// Convierte un query param opcional en una variante de estado visual.
UiStateVariant parseUiStateVariant(String? rawValue) {
  return switch (rawValue) {
    'loading' => UiStateVariant.loading,
    'empty' => UiStateVariant.empty,
    'error' => UiStateVariant.error,
    _ => UiStateVariant.success,
  };
}
