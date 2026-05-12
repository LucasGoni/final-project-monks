import { onCall } from 'firebase-functions/v2/https';
import type { CallableRequest } from 'firebase-functions/v2/https';
import { getAdminFirestore } from '../../core/firebase/admin-app.js';
import { assertAuthenticated } from '../../shared/auth/assert-authenticated.js';
import { toHttpsError } from '../../shared/errors/app-error.js';
import { FirestoreUserProfileRepository } from '../../users/data/firestore-user-profile.repository.js';
import { bootstrapUserSession } from '../../users/services/provision-user-profile.service.js';

const repository = new FirestoreUserProfileRepository(getAdminFirestore());

/// Devuelve la sesión de negocio que el frontend necesita al entrar.
export async function bootstrapUserSessionLogic(request: CallableRequest) {
  const auth = assertAuthenticated(request);
  return await bootstrapUserSession(repository, auth.uid);
}

export const bootstrapUserSessionFunction = onCall(async (request) => {
  try {
    return await bootstrapUserSessionLogic(request);
  } catch (error) {
    throw toHttpsError(error);
  }
});
