import type { CallableRequest } from 'firebase-functions/v2/https';
import { AppError } from '../errors/app-error.js';
import { assertAuthenticated } from './assert-authenticated.js';

/// Verifica que la request autenticada pertenezca a un administrador.
export function assertAdmin(request: CallableRequest) {
  const auth = assertAuthenticated(request);
  if (auth.token.role !== 'admin') {
    throw new AppError('permission-denied', 'Admin access is required.');
  }

  return auth;
}
