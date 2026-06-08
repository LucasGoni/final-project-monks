import type { CallableRequest } from 'firebase-functions/v2/https';
import { getAdminFirestore } from '../../../core/firebase/admin-app';
import { assertAuthenticated } from '../../../shared/auth/assert-authenticated';
import { updateUserFullName } from '../../../users/services/provision-user-profile.service';
import { updateProfileLogic } from '../update-profile';

jest.mock('../../../core/firebase/admin-app', () => ({
  getAdminFirestore: jest.fn(),
}));

jest.mock('../../../shared/auth/assert-authenticated', () => ({
  assertAuthenticated: jest.fn(),
}));

jest.mock('../../../users/data/firestore-user-profile.repository');
jest.mock('../../../users/services/provision-user-profile.service');

describe('updateProfileLogic', () => {
  beforeEach(() => {
    (getAdminFirestore as jest.Mock).mockReturnValue({});
    (assertAuthenticated as jest.Mock).mockReturnValue({ uid: 'user-uid' });
  });

  it('should update own full name', async () => {
    const request = {
      auth: { uid: 'user-uid', token: {} },
      data: { fullName: 'Nuevo Nombre', email: 'ignored@example.com' },
    } as unknown as CallableRequest;

    const result = await updateProfileLogic(request);

    expect(result).toEqual({ success: true });
    expect(updateUserFullName).toHaveBeenCalledWith(expect.anything(), 'user-uid', 'Nuevo Nombre');
  });

  it('should reject empty full name', async () => {
    const request = {
      auth: { uid: 'user-uid', token: {} },
      data: { fullName: '   ' },
    } as unknown as CallableRequest;

    await expect(updateProfileLogic(request)).rejects.toThrow('Valid fullName is required.');
  });
});
