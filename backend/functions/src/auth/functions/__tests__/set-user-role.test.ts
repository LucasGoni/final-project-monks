import type { CallableRequest } from 'firebase-functions/v2/https';
import { setUserRoleLogic } from '../set-user-role';

jest.mock('../../../core/firebase/admin-app');
jest.mock('../../../users/data/firestore-user-profile.repository');
jest.mock('../../../users/services/provision-user-profile.service');

describe('setUserRoleLogic', () => {
  it('should update role on valid request', async () => {
    const mockRequest = {
      auth: { uid: 'admin-uid', token: { role: 'admin' } },
      data: { uid: 'user-uid', role: 'editor' },
    } as unknown as CallableRequest;

    const result = await setUserRoleLogic(mockRequest);
    expect(result).toEqual({ success: true });
  });

  it('should throw on invalid role', async () => {
    const mockRequest = {
      auth: { uid: 'admin-uid', token: { role: 'admin' } },
      data: { uid: 'user-uid', role: 'invalid' },
    } as unknown as CallableRequest;

    await expect(setUserRoleLogic(mockRequest)).rejects.toThrow('Valid uid and role are required.');
  });
});