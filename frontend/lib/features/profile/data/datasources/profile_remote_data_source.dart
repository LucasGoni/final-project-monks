import 'package:monk_doc/shared/models/app_user.dart';

/// Define la interfaz futura para perfil remoto.
abstract class ProfileRemoteDataSource {
  Future<AppUser> getProfile();
}
