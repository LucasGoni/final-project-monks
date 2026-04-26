import 'package:monk_doc/features/profile/data/datasources/profile_remote_data_source.dart';
import 'package:monk_doc/shared/mocks/mock_data.dart';
import 'package:monk_doc/shared/models/app_user.dart';

/// Devuelve el perfil mock del usuario actual.
class ProfileMockDataSource implements ProfileRemoteDataSource {
  @override
  Future<AppUser> getProfile() async => MockData.currentUser;
}
