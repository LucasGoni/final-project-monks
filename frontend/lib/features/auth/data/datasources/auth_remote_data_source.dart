import 'package:monk_doc/shared/models/app_user.dart';

/// Define la interfaz futura para obtener auth desde backend.
abstract class AuthRemoteDataSource {
  Future<bool> isAuthenticated();

  Future<AppUser> getCurrentUser();
}
