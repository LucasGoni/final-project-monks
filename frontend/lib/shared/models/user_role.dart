enum UserRole {
  reader('reader', 'Lector'),
  editor('editor', 'Editor'),
  admin('admin', 'Administrador'),
  reviewer('reviewer', 'Revisor');

  const UserRole(this.value, this.label);

  final String value;
  final String label;

  static const List<UserRole> assignableRoles = <UserRole>[
    reader,
    editor,
    admin,
  ];

  static UserRole? fromStoredValue(String rawRole) {
    switch (rawRole.trim().toLowerCase()) {
      case 'reader':
      case 'lector':
        return UserRole.reader;
      case 'editor':
        return UserRole.editor;
      case 'admin':
      case 'administrador':
        return UserRole.admin;
      case 'reviewer':
      case 'revisor':
        return UserRole.reviewer;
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
  bool get canEditDocuments {
    final role = asUserRole;
    return role == UserRole.admin || role == UserRole.editor;
  }
}
