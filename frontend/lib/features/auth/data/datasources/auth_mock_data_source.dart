import 'package:monk_doc/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:monk_doc/shared/mocks/mock_data.dart';
import 'package:monk_doc/shared/models/app_user.dart';

/// Devuelve auth mock mientras Firebase no está integrado.
class AuthMockDataSource implements AuthRemoteDataSource {
  @override
  Future<AppUser> getCurrentUser() async => MockData.currentUser;

  @override
  Future<bool> isAuthenticated() async => true;
}
