/// Agrupa la información resumida de un rol del sistema.
class RolePermission {
  const RolePermission({
    required this.id,
    required this.name,
    required this.description,
    required this.usersCountLabel,
  });

  final String id;
  final String name;
  final String description;
  final String usersCountLabel;
}
