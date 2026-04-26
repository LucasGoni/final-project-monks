import 'package:monk_doc/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:monk_doc/features/auth/domain/repositories/auth_repository.dart';
import 'package:monk_doc/shared/models/app_user.dart';

/// Implementa el repositorio de auth contra un datasource abstracto.
class MockAuthRepository implements AuthRepository {
  const MockAuthRepository(this._dataSource);

  final AuthRemoteDataSource _dataSource;

  @override
  Future<AppUser> getCurrentUser() => _dataSource.getCurrentUser();

  @override
  Future<bool> isAuthenticated() => _dataSource.isAuthenticated();
}
