import 'package:monk_doc/features/settings/data/datasources/settings_remote_data_source.dart';
import 'package:monk_doc/shared/mocks/mock_data.dart';
import 'package:monk_doc/shared/models/settings_item.dart';

/// Devuelve ajustes mock mientras no exista backend.
class SettingsMockDataSource implements SettingsRemoteDataSource {
  @override
  Future<List<SettingsItem>> getSettingsItems() async => MockData.settings;
}
