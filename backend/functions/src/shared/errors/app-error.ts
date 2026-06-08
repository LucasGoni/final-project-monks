import { HttpsError } from 'firebase-functions/v2/https';

/// Modela un error de dominio que luego puede traducirse a HTTPS.
export class AppError extends Error {
  constructor(
    public readonly code: HttpsError['code'],
    message: string,
    public readonly details?: unknown,
  ) {
    super(message);
    this.name = 'AppError';
  }
}

/// Convierte errores internos a un formato estándar para Cloud Functions.
export function toHttpsError(error: unknown): HttpsError {
  if (error instanceof HttpsError) {
    return error;
  }

  if (error instanceof AppError) {
    return new HttpsError(error.code, error.message, error.details);
  }

  return new HttpsError('internal', 'Unexpected backend error.');
}
