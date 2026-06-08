import type { Firestore } from 'firebase-admin/firestore';
import { FirestoreUserProfileRepository } from '../firestore-user-profile.repository';
import type { UserProfile } from '../../domain/user-profile';

describe('FirestoreUserProfileRepository', () => {
  let mockFirestore: jest.Mocked<Firestore>;
  let repository: FirestoreUserProfileRepository;

  beforeEach(() => {
    const mockDoc = {
      get: jest.fn(),
      set: jest.fn(),
    };
    const mockCollection = {
      doc: jest.fn().mockReturnValue(mockDoc),
    };
    mockFirestore = {
      collection: jest.fn().mockReturnValue(mockCollection),
    } as any;
    repository = new FirestoreUserProfileRepository(mockFirestore);
  });

  describe('findById', () => {
    it('should return profile if exists', async () => {
      const mockProfile: UserProfile = {
        uid: 'test-uid',
        email: 'test@example.com',
        fullName: 'Test User',
        initials: 'TU',
        photoUrl: null,
        provider: 'password',
        role: 'lector',
        status: 'active',
        workspaceId: 'default',
        createdAt: {} as any,
        lastLoginAt: {} as any,
        emailVerified: true,
      };
      const mockSnapshot = { exists: true, data: () => mockProfile };
      const mockDoc = { get: jest.fn().mockResolvedValue(mockSnapshot) };
      const mockCollection = { doc: jest.fn().mockReturnValue(mockDoc) };
      mockFirestore.collection.mockReturnValue(mockCollection as any);

      const result = await repository.findById('test-uid');
      expect(result).toEqual(mockProfile);
    });

    it('should return null if not exists', async () => {
      const mockSnapshot = { exists: false };
      const mockDoc = { get: jest.fn().mockResolvedValue(mockSnapshot) };
      const mockCollection = { doc: jest.fn().mockReturnValue(mockDoc) };
      mockFirestore.collection.mockReturnValue(mockCollection as any);

      const result = await repository.findById('test-uid');
      expect(result).toBeNull();
    });
  });

  describe('set', () => {
    it('should call set with merge', async () => {
      const mockDoc = { set: jest.fn() };
      const mockCollection = { doc: jest.fn().mockReturnValue(mockDoc) };
      mockFirestore.collection.mockReturnValue(mockCollection as any);

      const profile: UserProfile = {
        uid: 'test-uid',
        email: 'test@example.com',
        fullName: 'Test User',
        initials: 'TU',
        photoUrl: null,
        provider: 'password',
        role: 'lector',
        status: 'active',
        workspaceId: 'default',
        createdAt: {} as any,
        lastLoginAt: {} as any,
        emailVerified: true,
      };

      await repository.set(profile);
      expect(mockDoc.set).toHaveBeenCalledWith(profile, { merge: true });
    });
  });

  describe('update', () => {
    it('should call set with merge for update', async () => {
      const mockDoc = { set: jest.fn() };
      const mockCollection = { doc: jest.fn().mockReturnValue(mockDoc) };
      mockFirestore.collection.mockReturnValue(mockCollection as any);

      const data = { role: 'editor' as const };

      await repository.update('test-uid', data);
      expect(mockDoc.set).toHaveBeenCalledWith(data, { merge: true });
    });
  });

});
