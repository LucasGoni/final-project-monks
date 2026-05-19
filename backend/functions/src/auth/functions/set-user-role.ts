import { onCall } from 'firebase-functions/v2/https';
import type { CallableRequest } from 'firebase-functions/v2/https';
import { getAdminFirestore } from '../../core/firebase/admin-app.js';
import { assertAdmin } from '../../shared/auth/assert-admin.js';
import { AppError, toHttpsError } from '../../shared/errors/app-error.js';
import {
  normalizeUserRole,
  type UserRole,
} from '../../users/domain/user-profile.js';
import { FirestoreUserProfileRepository } from '../../users/data/firestore-user-profile.repository.js';
import { updateUserRole } from '../../users/services/provision-user-profile.service.js';

const repository = new FirestoreUserProfileRepository(getAdminFirestore());
const ALLOWED_ROLES: ReadonlySet<UserRole> = new Set([
  'admin',
  'editor',
  'reviewer',
  'reader',
]);

/// Permite a un admin actualizar el rol interno de otro usuario.
export async function setUserRoleLogic(request: CallableRequest) {
  await assertAdmin(request);
  const uid = String(request.data?.uid ?? '');
  const role = normalizeUserRole(String(request.data?.role ?? ''));

  if (!uid || role === null || !ALLOWED_ROLES.has(role)) {
    throw new AppError('invalid-argument', 'Valid uid and role are required.');
  }

  await updateUserRole(repository, uid, role);
  return { success: true };
}

export const setUserRoleFunction = onCall(async (request) => {
  try {
    return await setUserRoleLogic(request);
  } catch (error) {
    throw toHttpsError(error);
  }
});
