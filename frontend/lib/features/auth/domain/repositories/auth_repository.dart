import 'package:monk_doc/shared/models/app_user.dart';

/// Define el contrato de autenticación para el frontend.
abstract class AuthRepository {
  Future<bool> isAuthenticated();

  Future<AppUser> getCurrentUser();
}
