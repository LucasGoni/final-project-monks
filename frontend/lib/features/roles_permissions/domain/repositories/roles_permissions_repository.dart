import 'package:monk_doc/shared/models/role_permission.dart';

/// Define el contrato del módulo de roles y permisos.
abstract class RolesPermissionsRepository {
  Future<List<RolePermission>> getRoles();
}
