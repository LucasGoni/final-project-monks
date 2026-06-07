import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monk_doc/shared/models/user_role.dart';
import 'package:monk_doc/shared/providers/firebase_client_providers.dart';

class UserAdminService {
  UserAdminService(this._functions);

  final FirebaseFunctions _functions;

  Future<void> assignUserRole({
    required String userId,
    required UserRole role,
  }) async {
    final callable = _functions.httpsCallable('setUserRole');
    await callable.call(<String, dynamic>{
      'uid': userId,
      'role': role.value,
    });
  }

  Future<void> setUserStatus({
    required String userId,
    required String status,
  }) async {
    final callable = _functions.httpsCallable('setUserStatus');
    await callable.call(<String, dynamic>{
      'uid': userId,
      'status': status,
    });
  }
}

final userAdminServiceProvider = Provider<UserAdminService>((ref) {
  return UserAdminService(ref.read(firebaseFunctionsProvider));
});
