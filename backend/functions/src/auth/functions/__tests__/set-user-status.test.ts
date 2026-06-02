import type { CallableRequest } from 'firebase-functions/v2/https';
import { setUserStatusLogic } from '../set-user-status';

jest.mock('../../../core/firebase/admin-app', () => ({ getAdminFirestore: jest.fn() }));
jest.mock('../../../shared/auth/assert-admin', () => ({
  assertAdmin: jest.fn().mockResolvedValue({ uid: 'admin-uid' }),
}));
jest.mock('../../../users/data/firestore-user-profile.repository');
jest.mock('../../../users/services/provision-user-profile.service');

describe('setUserStatusLogic', () => {
  it('should update status on valid request', async () => {
    const mockRequest = {
      auth: { uid: 'admin-uid', token: { role: 'admin' } },
      data: { uid: 'user-uid', status: 'disabled' },
    } as unknown as CallableRequest;

    const result = await setUserStatusLogic(mockRequest);
    expect(result).toEqual({ success: true });
  });

  it('should throw on invalid status', async () => {
    const mockRequest = {
      auth: { uid: 'admin-uid', token: { role: 'admin' } },
      data: { uid: 'user-uid', status: 'invalid' },
    } as unknown as CallableRequest;

    await expect(setUserStatusLogic(mockRequest)).rejects.toThrow('Valid uid and status are required.');
  });
});