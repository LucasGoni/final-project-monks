import type { CallableRequest } from 'firebase-functions/v2/https';
import { AppError } from '../errors/app-error.js';

/// Verifica que una callable request tenga un usuario autenticado.
export function assertAuthenticated(request: CallableRequest) {
  if (!request.auth?.uid) {
    throw new AppError('unauthenticated', 'Authentication is required.');
  }

  return request.auth;
}
