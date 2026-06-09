enum UserRole {
  lector('lector', 'Lector'),
  editor('editor', 'Editor'),
  admin('admin', 'Administrador');

  const UserRole(this.value, this.label);

  final String value;
  final String label;

  static const List<UserRole> assignableRoles = <UserRole>[
    lector,
    editor,
    admin,
  ];

  static UserRole? fromStoredValue(String rawRole) {
    switch (rawRole.trim().toLowerCase()) {
      case 'lector':
      case 'viewer':
      case 'reader':
      case 'reviewer':
      case 'revisor':
        return UserRole.lector;
      case 'editor':
        return UserRole.editor;
      case 'admin':
      case 'administrador':
        return UserRole.admin;
      default:
        return null;
    }
  }

  static String normalizeStoredValue(String rawRole) {
    return fromStoredValue(rawRole)?.value ?? rawRole.trim();
  }
}

extension UserRoleX on String {
  UserRole? get asUserRole => UserRole.fromStoredValue(this);
  bool get isAdminRole => asUserRole == UserRole.admin;
  bool get canCreateOwnDocuments {
    final role = asUserRole;
    return role == UserRole.admin ||
        role == UserRole.editor ||
        role == UserRole.lector;
  }

  bool get canEditDocuments {
    final role = asUserRole;
    return role == UserRole.admin || role == UserRole.editor;
  }
}
