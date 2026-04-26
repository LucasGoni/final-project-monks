import 'package:monk_doc/features/settings/data/datasources/settings_remote_data_source.dart';
import 'package:monk_doc/features/settings/domain/repositories/settings_repository.dart';
import 'package:monk_doc/shared/models/settings_item.dart';

/// Implementa el repositorio de ajustes contra un datasource abstracto.
class MockSettingsRepository implements SettingsRepository {
  const MockSettingsRepository(this._dataSource);

  final SettingsRemoteDataSource _dataSource;

  @override
  Future<List<SettingsItem>> getSettingsItems() =>
      _dataSource.getSettingsItems();
}
