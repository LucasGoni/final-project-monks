import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monk_doc/shared/models/app_user.dart';
import 'package:monk_doc/shared/providers/firebase_providers.dart';

/// =====================================================
/// Helpers internos de usuario
/// =====================================================
String _normalizeStoredRole(dynamic value) {
  return (value ?? '').toString();
}

String _buildInitials(String fullName) {
  final parts = fullName.trim().split(' ');
  if (parts.isEmpty || parts.first.isEmpty) return '';
  if (parts.length == 1) return parts.first[0].toUpperCase();
  return (parts[0][0] + parts[1][0]).toUpperCase();
}

/// =====================================================
/// Firestore provider: lista de usuarios
/// =====================================================
/// Provee un stream de todos los usuarios ordenados por nombre completo.
final usersProvider = StreamProvider<List<AppUser>>((ref) {
  final firestore = ref.read(firebaseFirestoreProvider);

  return firestore.collection('users').snapshots().map((snapshot) {
    return snapshot.docs.map((doc) {
      final data = doc.data();
      final fullName = (data['fullName'] ?? '').toString();

      return AppUser(
        id: doc.id,
        email: (data['email'] ?? '').toString(),
        fullName: fullName,
        initials: (data['initials'] ?? _buildInitials(fullName)).toString(),
        role: _normalizeStoredRole(data['role']),
        memberSince: (data['memberSince'] ?? '').toString(),
      );
    }).toList()
      ..sort(
        (a, b) => a.fullName.toLowerCase().compareTo(b.fullName.toLowerCase()),
      );
  });
});
