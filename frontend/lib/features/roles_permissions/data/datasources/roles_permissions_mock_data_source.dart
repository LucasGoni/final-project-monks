import 'package:monk_doc/features/roles_permissions/data/datasources/roles_permissions_remote_data_source.dart';
import 'package:monk_doc/shared/mocks/mock_data.dart';
import 'package:monk_doc/shared/models/role_permission.dart';

/// Devuelve roles mock para el panel admin.
class RolesPermissionsMockDataSource
    implements RolesPermissionsRemoteDataSource {
  @override
  Future<List<RolePermission>> getRoles() async => MockData.roles;
}
