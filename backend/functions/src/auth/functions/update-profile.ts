import { onCall, type CallableRequest } from 'firebase-functions/v2/https';
import { getAdminFirestore } from '../../core/firebase/admin-app.js';
import { assertAuthenticated } from '../../shared/auth/assert-authenticated.js';
import { AppError, toHttpsError } from '../../shared/errors/app-error.js';
import { FirestoreUserProfileRepository } from '../../users/data/firestore-user-profile.repository.js';
import { updateUserFullName } from '../../users/services/provision-user-profile.service.js';

const repository = new FirestoreUserProfileRepository(getAdminFirestore());

export async function updateProfileLogic(request: CallableRequest): Promise<{ success: boolean }> {
  const auth = assertAuthenticated(request);
  const fullName = String(request.data?.fullName ?? '').trim();

  if (!fullName) {
    throw new AppError('invalid-argument', 'Valid fullName is required.');
  }

  await updateUserFullName(repository, auth.uid, fullName);
  return { success: true };
}

export const updateProfileFunction = onCall(async (request) => {
  try {
    return await updateProfileLogic(request);
  } catch (error) {
    throw toHttpsError(error);
  }
});
