const mockLoggerInfo = jest.fn();
const mockLoggerWarn = jest.fn();
const mockGetAdminFirestore = jest.fn(() => ({ firestore: true }));
const mockProvisionUserProfile = jest.fn();
const mockOnCreate = jest.fn((handler) => handler);
const mockRepositoryInstance = { kind: 'repository' };
const MockFirestoreUserProfileRepository = jest
  .fn()
  .mockImplementation(() => mockRepositoryInstance);

jest.mock('firebase-functions', () => ({
  logger: {
    info: mockLoggerInfo,
    warn: mockLoggerWarn,
  },
}));

jest.mock('firebase-functions/v1/auth', () => ({
  user: jest.fn(() => ({
    onCreate: mockOnCreate,
  })),
}));

jest.mock('../../../core/firebase/admin-app.js', () => ({
  getAdminFirestore: mockGetAdminFirestore,
}));

jest.mock('../../../users/data/firestore-user-profile.repository.js', () => ({
  FirestoreUserProfileRepository: MockFirestoreUserProfileRepository,
}));

jest.mock('../../../users/services/provision-user-profile.service.js', () => ({
  provisionUserProfile: mockProvisionUserProfile,
}));

import type { UserRecord } from 'firebase-admin/auth';
import { onAuthUserCreated } from '../on-auth-user-created';

describe('onAuthUserCreated', () => {
  beforeEach(() => {
    jest.clearAllMocks();
  });

  it('should provision the internal profile for a created auth user', async () => {
    const createdUser = {
      uid: 'user-123',
      email: 'user@example.com',
    } as UserRecord;

    await onAuthUserCreated(createdUser);

    expect(mockLoggerInfo).toHaveBeenCalledWith(
      'Provisioning internal auth profile',
      { uid: 'user-123' },
    );
    expect(mockProvisionUserProfile).toHaveBeenCalledWith(
      mockRepositoryInstance,
      createdUser,
    );
  });

  it('should skip users without email', async () => {
    const createdUser = {
      uid: 'user-123',
      email: '',
    } as UserRecord;

    await onAuthUserCreated(createdUser);

    expect(mockLoggerWarn).toHaveBeenCalledWith(
      'Skipping auth profile provisioning without email',
      { uid: 'user-123' },
    );
    expect(mockLoggerInfo).not.toHaveBeenCalled();
    expect(mockProvisionUserProfile).not.toHaveBeenCalled();
  });
});
