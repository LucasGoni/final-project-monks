const mockLoggerInfo = jest.fn();
const mockGetAdminFirestore = jest.fn(() => ({ firestore: true }));
const mockArchiveUserProfile = jest.fn();
const mockOnDelete = jest.fn((handler) => handler);
const mockRepositoryInstance = { kind: 'repository' };
const MockFirestoreUserProfileRepository = jest
  .fn()
  .mockImplementation(() => mockRepositoryInstance);

jest.mock('firebase-functions', () => ({
  logger: {
    info: mockLoggerInfo,
  },
}));

jest.mock('firebase-functions/v1/auth', () => ({
  user: jest.fn(() => ({
    onDelete: mockOnDelete,
  })),
}));

jest.mock('../../../core/firebase/admin-app.js', () => ({
  getAdminFirestore: mockGetAdminFirestore,
}));

jest.mock('../../../users/data/firestore-user-profile.repository.js', () => ({
  FirestoreUserProfileRepository: MockFirestoreUserProfileRepository,
}));

jest.mock('../../../users/services/provision-user-profile.service.js', () => ({
  archiveUserProfile: mockArchiveUserProfile,
}));

import type { UserRecord } from 'firebase-admin/auth';
import { onAuthUserDeleted } from '../on-auth-user-deleted';

describe('onAuthUserDeleted', () => {
  beforeEach(() => {
    jest.clearAllMocks();
  });

  it('should archive the internal profile for a deleted auth user', async () => {
    const deletedUser = {
      uid: 'user-456',
    } as UserRecord;

    await onAuthUserDeleted(deletedUser);

    expect(mockLoggerInfo).toHaveBeenCalledWith(
      'Archiving internal auth profile',
      { uid: 'user-456' },
    );
    expect(mockArchiveUserProfile).toHaveBeenCalledWith(
      mockRepositoryInstance,
      'user-456',
    );
  });
});
