import { HttpsError } from 'firebase-functions/v2/https';
import { AppError, toHttpsError } from '../app-error';

describe('AppError', () => {
  it('should create an AppError with code and message', () => {
    const error = new AppError('invalid-argument', 'Test message');
    expect(error.code).toBe('invalid-argument');
    expect(error.message).toBe('Test message');
    expect(error.name).toBe('AppError');
  });
});

describe('toHttpsError', () => {
  it('should return HttpsError if already HttpsError', () => {
    const httpsError = new HttpsError('internal', 'Test');
    expect(toHttpsError(httpsError)).toBe(httpsError);
  });

  it('should convert AppError to HttpsError', () => {
    const appError = new AppError('not-found', 'User not found');
    const result = toHttpsError(appError);
    expect(result).toBeInstanceOf(HttpsError);
    expect(result.code).toBe('not-found');
    expect(result.message).toBe('User not found');
  });

  it('should convert unknown error to internal HttpsError', () => {
    const unknownError = new Error('Unknown error');
    const result = toHttpsError(unknownError);
    expect(result).toBeInstanceOf(HttpsError);
    expect(result.code).toBe('internal');
    expect(result.message).toBe('Unexpected backend error.');
  });
});