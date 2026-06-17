import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monk_doc/shared/models/app_user.dart';
import 'package:monk_doc/shared/models/user_role.dart';
import 'package:monk_doc/shared/providers/firebase_client_providers.dart';

class SessionAuthService {
  SessionAuthService(this._auth, this._firestore, this._functions);

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final FirebaseFunctions _functions;

  Future<void> signInWithPassword({
    required String email,
    required String password,
  }) async {
    await _auth.signInWithEmailAndPassword(email: email, password: password);
  }

  Future<void> logout() async {
    await _auth.signOut();
  }

  Future<void> bootstrapUserSession() async {
    await _functions.httpsCallable('bootstrapUserSession').call();
  }

  Future<AppUser?> updateProfileName({
    required String fullName,
  }) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      return null;
    }

    final normalizedName = fullName.trim();
    if (normalizedName.isEmpty) {
      throw Exception('El nombre no puede estar vacío');
    }

    final initials = _buildInitials(normalizedName);

    await Future.wait([
      _firestore.collection('users').doc(uid).update({
        'fullName': normalizedName,
        'initials': initials,
      }),
      _auth.currentUser!.updateDisplayName(normalizedName),
    ]);

    return loadUserProfile(uid);
  }

  Future<AppUser?> loadUserProfile(String uid) async {
    final doc = await _firestore.collection('users').doc(uid).get();
    if (!doc.exists) {
      return null;
    }

    final data = doc.data()!;
    final fullName = (data['fullName'] ?? '').toString();
    return AppUser(
      id: doc.id,
      email: (data['email'] ?? '').toString(),
      fullName: fullName,
      initials: (data['initials'] ?? _buildInitials(fullName)).toString(),
      role: _normalizeStoredRole(data['role']),
      memberSince: (data['memberSince'] ?? '').toString(),
    );
  }

  String _normalizeStoredRole(dynamic value) {
    return UserRole.normalizeStoredValue((value ?? '').toString());
  }

  String _buildInitials(String fullName) {
    final parts = fullName.trim().split(' ');
    if (parts.isEmpty || parts.first.isEmpty) return '';
    if (parts.length == 1) {
      return parts.first[0].toUpperCase();
    }
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }
}

final sessionAuthServiceProvider = Provider<SessionAuthService>((ref) {
  return SessionAuthService(
    ref.read(firebaseAuthProvider),
    ref.read(firebaseFirestoreProvider),
    ref.read(firebaseFunctionsProvider),
  );
});
