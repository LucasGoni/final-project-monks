import type { CallableRequest } from 'firebase-functions/v2/https';
import { assertAuthenticated } from '../assert-authenticated';

describe('assertAuthenticated', () => {
  it('should return auth if uid exists', () => {
    const mockAuth = { uid: 'test-uid', token: { role: 'lector' } };
    const mockRequest = { auth: mockAuth } as unknown as CallableRequest;

    const result = assertAuthenticated(mockRequest);
    expect(result).toBe(mockAuth);
  });

  it('should throw AppError if auth is missing', () => {
    const mockRequest = {} as CallableRequest;

    expect(() => assertAuthenticated(mockRequest)).toThrow('Authentication is required.');
  });

  it('should throw AppError if uid is missing', () => {
    const mockRequest = { auth: {} } as CallableRequest;

    expect(() => assertAuthenticated(mockRequest)).toThrow('Authentication is required.');
  });
});
