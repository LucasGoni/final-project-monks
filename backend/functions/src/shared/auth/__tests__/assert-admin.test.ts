import type { CallableRequest } from 'firebase-functions/v2/https';
import { assertAdmin } from '../assert-admin';

describe('assertAdmin', () => {
  it('should return auth if role is admin', () => {
    const mockAuth = { uid: 'test-uid', token: { role: 'admin' } };
    const mockRequest = { auth: mockAuth } as unknown as CallableRequest;

    const result = assertAdmin(mockRequest);
    expect(result).toBe(mockAuth);
  });

  it('should throw AppError if role is not admin', () => {
    const mockAuth = { uid: 'test-uid', token: { role: 'reader' } };
    const mockRequest = { auth: mockAuth } as unknown as CallableRequest;

    expect(() => assertAdmin(mockRequest)).toThrow('Admin access is required.');
  });
});