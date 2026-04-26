import 'package:monk_doc/shared/models/settings_item.dart';

/// Define la interfaz futura para ajustes remotos.
abstract class SettingsRemoteDataSource {
  Future<List<SettingsItem>> getSettingsItems();
}
