import { onCall } from 'firebase-functions/v2/https';
import type { CallableRequest } from 'firebase-functions/v2/https';
import { getAdminFirestore } from '../../core/firebase/admin-app.js';
import { assertAdmin } from '../../shared/auth/assert-admin.js';
import { AppError, toHttpsError } from '../../shared/errors/app-error.js';
import type { UserStatus } from '../../users/domain/user-profile.js';
import { FirestoreUserProfileRepository } from '../../users/data/firestore-user-profile.repository.js';
import { updateUserStatus } from '../../users/services/provision-user-profile.service.js';

const repository = new FirestoreUserProfileRepository(getAdminFirestore());
const ALLOWED_STATUSES: ReadonlySet<UserStatus> = new Set([
  'active',
  'disabled',
  'pending_invite',
]);

/// Permite a un admin actualizar el estado de acceso de un usuario.
export async function setUserStatusLogic(request: CallableRequest) {
  await assertAdmin(request);
  const uid = String(request.data?.uid ?? '');
  const status = String(request.data?.status ?? '') as UserStatus;

  if (!uid || !ALLOWED_STATUSES.has(status)) {
    throw new AppError(
      'invalid-argument',
      'Valid uid and status are required.',
    );
  }

  await updateUserStatus(repository, uid, status);
  return { success: true };
}

export const setUserStatusFunction = onCall(async (request) => {
  try {
    return await setUserStatusLogic(request);
  } catch (error) {
    throw toHttpsError(error);
  }
});
