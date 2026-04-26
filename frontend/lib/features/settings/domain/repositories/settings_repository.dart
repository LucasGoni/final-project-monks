import 'package:monk_doc/shared/models/settings_item.dart';

/// Define el contrato del módulo de ajustes.
abstract class SettingsRepository {
  Future<List<SettingsItem>> getSettingsItems();
}
