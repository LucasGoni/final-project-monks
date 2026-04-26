import 'package:monk_doc/shared/models/role_permission.dart';

/// Define la interfaz futura para roles remotos.
abstract class RolesPermissionsRemoteDataSource {
  Future<List<RolePermission>> getRoles();
}
