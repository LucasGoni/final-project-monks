import 'package:monk_doc/features/roles_permissions/data/datasources/roles_permissions_remote_data_source.dart';
import 'package:monk_doc/features/roles_permissions/domain/repositories/roles_permissions_repository.dart';
import 'package:monk_doc/shared/models/role_permission.dart';

/// Implementa el repositorio de roles contra un datasource abstracto.
class MockRolesPermissionsRepository implements RolesPermissionsRepository {
  const MockRolesPermissionsRepository(this._dataSource);

  final RolesPermissionsRemoteDataSource _dataSource;

  @override
  Future<List<RolePermission>> getRoles() => _dataSource.getRoles();
}
