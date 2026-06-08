import type { CallableRequest } from 'firebase-functions/v2/https';
import { setUserRoleLogic } from '../set-user-role';
import { getAdminFirestore } from '../../../core/firebase/admin-app';
import { updateUserRole } from '../../../users/services/provision-user-profile.service';

jest.mock('../../../core/firebase/admin-app');
jest.mock('../../../users/data/firestore-user-profile.repository');
jest.mock('../../../users/services/provision-user-profile.service');

describe('setUserRoleLogic', () => {
  beforeEach(() => {
    const mockGet = jest.fn().mockResolvedValue({ data: () => ({ role: 'admin' }) });
    const mockDoc = jest.fn().mockReturnValue({ get: mockGet });
    const mockCollection = jest.fn().mockReturnValue({ doc: mockDoc });
    (getAdminFirestore as jest.Mock).mockReturnValue({
      collection: mockCollection,
    });
  });

  it('should update role on valid request', async () => {
    const mockRequest = {
      auth: { uid: 'admin-uid', token: {} },
      data: { uid: 'user-uid', role: 'editor' },
    } as unknown as CallableRequest;

    const result = await setUserRoleLogic(mockRequest);
    expect(result).toEqual({ success: true });
    expect(updateUserRole).toHaveBeenCalledWith(expect.anything(), 'user-uid', 'editor');
  });

  it('should normalize legacy role labels to lector', async () => {
    const mockRequest = {
      auth: { uid: 'admin-uid', token: {} },
      data: { uid: 'user-uid', role: 'reviewer' },
    } as unknown as CallableRequest;

    const result = await setUserRoleLogic(mockRequest);

    expect(result).toEqual({ success: true });
    expect(updateUserRole).toHaveBeenCalledWith(expect.anything(), 'user-uid', 'lector');
  });

  it('should throw on invalid role', async () => {
    const mockRequest = {
      auth: { uid: 'admin-uid', token: {} },
      data: { uid: 'user-uid', role: 'invalid' },
    } as unknown as CallableRequest;

    await expect(setUserRoleLogic(mockRequest)).rejects.toThrow('Valid uid and role are required.');
  });

  it('should normalize legacy role labels', async () => {
    const mockRequest = {
      auth: { uid: 'admin-uid', token: {} },
      data: { uid: 'user-uid', role: 'Administrador' },
    } as unknown as CallableRequest;

    const result = await setUserRoleLogic(mockRequest);
    expect(result).toEqual({ success: true });
    expect(updateUserRole).toHaveBeenCalledWith(expect.anything(), 'user-uid', 'admin');
  });
});
