class AppUser {
  final String id;
  final String email;
  final String fullName;
  final String initials; // ✅
  final String role;
  final String memberSince;

  const AppUser({
    required this.id,
    required this.email,
    required this.fullName,
    required this.initials,
    required this.role,
    required this.memberSince,
  });

  AppUser copyWith({
    String? id,
    String? email,
    String? fullName,
    String? initials,
    String? role,
    String? memberSince,
  }) {
    return AppUser(
      id: id ?? this.id,
      email: email ?? this.email,
      fullName: fullName ?? this.fullName,
      initials: initials ?? this.initials,
      role: role ?? this.role,
      memberSince: memberSince ?? this.memberSince,
    );
  }
}
