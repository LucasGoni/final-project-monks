/// Representa al usuario autenticado dentro del frontend.
class AppUser {
  const AppUser({
    required this.id,
    required this.fullName,
    required this.email,
    required this.role,
    required this.initials,
    required this.memberSince,
  });

  final String id;
  final String fullName;
  final String email;
  final String role;
  final String initials;
  final String memberSince;

  /// Crea una copia parcial del usuario con los campos indicados.
  AppUser copyWith({
    String? id,
    String? fullName,
    String? email,
    String? role,
    String? initials,
    String? memberSince,
  }) {
    return AppUser(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      role: role ?? this.role,
      initials: initials ?? this.initials,
      memberSince: memberSince ?? this.memberSince,
    );
  }
}
