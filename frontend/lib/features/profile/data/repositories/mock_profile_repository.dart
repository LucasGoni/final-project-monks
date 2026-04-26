import 'package:monk_doc/features/profile/data/datasources/profile_remote_data_source.dart';
import 'package:monk_doc/features/profile/domain/repositories/profile_repository.dart';
import 'package:monk_doc/shared/models/app_user.dart';

/// Implementa el repositorio de perfil contra un datasource abstracto.
class MockProfileRepository implements ProfileRepository {
  const MockProfileRepository(this._dataSource);

  final ProfileRemoteDataSource _dataSource;

  @override
  Future<AppUser> getProfile() => _dataSource.getProfile();
}
