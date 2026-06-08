import type { CallableRequest } from 'firebase-functions/v2/https';
import { assertAdmin } from '../assert-admin';
import { getAdminFirestore } from '../../../core/firebase/admin-app';

jest.mock('../../../core/firebase/admin-app.js', () => ({
  getAdminFirestore: jest.fn(),
}));

describe('assertAdmin', () => {
  it('should return auth if Firestore role is admin', async () => {
    const mockAuth = { uid: 'test-uid', token: {} };
    const mockRequest = { auth: mockAuth } as unknown as CallableRequest;
    const mockGet = jest.fn().mockResolvedValue({ data: () => ({ role: 'Administrador' }) });
    const mockDoc = jest.fn().mockReturnValue({ get: mockGet });
    const mockCollection = jest.fn().mockReturnValue({ doc: mockDoc });

    (getAdminFirestore as jest.Mock).mockReturnValue({
      collection: mockCollection,
    });

    const result = await assertAdmin(mockRequest);
    expect(result).toBe(mockAuth);
  });

  it('should throw AppError if Firestore role is not admin', async () => {
    const mockAuth = { uid: 'test-uid', token: {} };
    const mockRequest = { auth: mockAuth } as unknown as CallableRequest;
    const mockGet = jest.fn().mockResolvedValue({ data: () => ({ role: 'lector' }) });
    const mockDoc = jest.fn().mockReturnValue({ get: mockGet });
    const mockCollection = jest.fn().mockReturnValue({ doc: mockDoc });

    (getAdminFirestore as jest.Mock).mockReturnValue({
      collection: mockCollection,
    });

    await expect(assertAdmin(mockRequest)).rejects.toThrow('Admin access is required.');
  });
});
