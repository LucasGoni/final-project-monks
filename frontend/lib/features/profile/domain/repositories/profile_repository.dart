import 'package:monk_doc/shared/models/app_user.dart';

/// Define el contrato del perfil de usuario.
abstract class ProfileRepository {
  Future<AppUser> getProfile();
}
