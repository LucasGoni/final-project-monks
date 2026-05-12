import type { CallableRequest } from 'firebase-functions/v2/https';
import { bootstrapUserSession } from '../../../users/services/provision-user-profile.service';
import { bootstrapUserSessionLogic } from '../bootstrap-user-session';

jest.mock('../../../core/firebase/admin-app');
jest.mock('../../../users/services/provision-user-profile.service');

describe('bootstrapUserSessionLogic', () => {
  let mockBootstrapUserSession: jest.MockedFunction<typeof bootstrapUserSession>;

  beforeEach(() => {
    mockBootstrapUserSession = bootstrapUserSession as jest.MockedFunction<typeof bootstrapUserSession>;
  });

  it('should return session on success', async () => {
    const mockAuth = { uid: 'test-uid' };
    const mockRequest = { auth: mockAuth } as unknown as CallableRequest;
    const mockSession = {
      uid: 'test-uid',
      email: 'test@example.com',
      fullName: 'Test User',
      role: 'reader' as const,
      status: 'active' as const,
      workspaceId: 'default',
      emailVerified: true,
    };
    mockBootstrapUserSession.mockResolvedValue(mockSession);

    const result = await bootstrapUserSessionLogic(mockRequest);

    expect(result).toBe(mockSession);
    expect(mockBootstrapUserSession).toHaveBeenCalledWith(expect.anything(), 'test-uid');
  });

  it('should throw on error', async () => {
    const mockRequest = { auth: { uid: 'test-uid' } } as unknown as CallableRequest;
    mockBootstrapUserSession.mockRejectedValue(new Error('Test error'));

    await expect(bootstrapUserSessionLogic(mockRequest)).rejects.toThrow('Test error');
  });
});
