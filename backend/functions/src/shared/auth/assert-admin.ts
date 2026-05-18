import type { CallableRequest } from 'firebase-functions/v2/https';
import { COLLECTIONS } from '../../config/constants.js';
import { getAdminFirestore } from '../../core/firebase/admin-app.js';
import { normalizeUserRole } from '../../users/domain/user-profile.js';
import { AppError } from '../errors/app-error.js';
import { assertAuthenticated } from './assert-authenticated.js';

/// Verifica que la request autenticada pertenezca a un administrador.
export async function assertAdmin(request: CallableRequest) {
  const auth = assertAuthenticated(request);
  const snapshot = await getAdminFirestore()
    .collection(COLLECTIONS.users)
    .doc(auth.uid)
    .get();

  const storedRole = snapshot.data()?.role;
  if (normalizeUserRole(typeof storedRole === 'string' ? storedRole : null) !== 'admin') {
    throw new AppError('permission-denied', 'Admin access is required.');
  }

  return auth;
}
