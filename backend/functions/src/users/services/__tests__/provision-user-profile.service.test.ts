import type { UserRecord } from 'firebase-admin/auth';
import { FieldValue } from 'firebase-admin/firestore';
import { getAdminAuth } from '../../../core/firebase/admin-app';
import type { UserProfileRepository } from '../../data/user-profile.repository';
import {
  archiveUserProfile,
  bootstrapUserSession,
  buildInitialProfile,
  provisionUserProfile,
  updateUserFullName,
  updateUserRole,
  updateUserStatus,
} from '../provision-user-profile.service';

jest.mock('../../../core/firebase/admin-app.js');

describe('provision-user-profile.service', () => {
  let mockRepository: jest.Mocked<UserProfileRepository>;
  let mockAuth: jest.Mocked<any>;

  beforeEach(() => {
    mockRepository = {
      findById: jest.fn(),
      set: jest.fn(),
      update: jest.fn(),
    };
    mockAuth = {
      getUser: jest.fn(),
      setCustomUserClaims: jest.fn(),
      updateUser: jest.fn(),
    };
    (getAdminAuth as jest.Mock).mockReturnValue(mockAuth);
  });

  describe('buildInitialProfile', () => {
    it('should build profile from UserRecord', () => {
      const user: UserRecord = {
        uid: 'test-uid',
        email: 'test@example.com',
        displayName: 'Test User',
        photoURL: 'http://example.com/photo.jpg',
        providerData: [{ providerId: 'google.com' }],
        emailVerified: true,
      } as UserRecord;

      const result = buildInitialProfile(user);
      expect(result.uid).toBe('test-uid');
      expect(result.email).toBe('test@example.com');
      expect(result.fullName).toBe('Test User');
      expect(result.photoUrl).toBe('http://example.com/photo.jpg');
      expect(result.provider).toBe('google.com');
      expect(result.role).toBe('lector');
      expect(result.status).toBe('active');
      expect(result.workspaceId).toBe('default');
      expect(result.emailVerified).toBe(true);
    });

    it('should handle missing displayName', () => {
      const user: UserRecord = {
        uid: 'test-uid',
        email: 'test@example.com',
        providerData: [{ providerId: 'password' }],
        emailVerified: false,
      } as UserRecord;

      const result = buildInitialProfile(user);
      expect(result.fullName).toBe('test');
    });
  });

  describe('provisionUserProfile', () => {
    it('should provision new profile', async () => {
      const user: UserRecord = {
        uid: 'test-uid',
        email: 'test@example.com',
        providerData: [{ providerId: 'password' }],
      } as UserRecord;

      mockRepository.findById.mockResolvedValue(null);

      await provisionUserProfile(mockRepository, user);

      expect(mockRepository.set).toHaveBeenCalled();
      expect(mockAuth.setCustomUserClaims).toHaveBeenCalledWith('test-uid', {
        role: 'lector',
        status: 'active',
        workspaceId: 'default',
      });
    });

    it('should not provision if profile exists', async () => {
      const user: UserRecord = {
        uid: 'test-uid',
        email: 'test@example.com',
      } as UserRecord;

      mockRepository.findById.mockResolvedValue({} as any);

      await provisionUserProfile(mockRepository, user);

      expect(mockRepository.set).not.toHaveBeenCalled();
      expect(mockAuth.setCustomUserClaims).toHaveBeenCalled();
    });
  });

  describe('archiveUserProfile', () => {
    it('should update status to disabled', async () => {
      await archiveUserProfile(mockRepository, 'test-uid');

      expect(mockRepository.update).toHaveBeenCalledWith('test-uid', {
        status: 'disabled',
      });
    });
  });

  describe('bootstrapUserSession', () => {
    it('should return session if active', async () => {
      const profile: any = {
        uid: 'test-uid',
        email: 'test@example.com',
        fullName: 'Test User',
        role: 'lector',
        status: 'active',
        workspaceId: 'default',
        emailVerified: true,
      };
      mockRepository.findById.mockResolvedValue(profile);

      const result = await bootstrapUserSession(mockRepository, 'test-uid');

      expect(result.uid).toBe('test-uid');
      expect(result.email).toBe('test@example.com');
      expect(result.role).toBe('lector');
      expect(mockRepository.update).toHaveBeenCalledWith('test-uid', {
        lastLoginAt: FieldValue.serverTimestamp(),
      });
    });

    it('should normalize legacy reviewer role to lector on bootstrap', async () => {
      const profile: any = {
        uid: 'test-uid',
        email: 'test@example.com',
        fullName: 'Test User',
        role: 'reviewer',
        status: 'active',
        workspaceId: 'default',
        emailVerified: true,
      };
      mockRepository.findById.mockResolvedValue(profile);

      const result = await bootstrapUserSession(mockRepository, 'test-uid');

      expect(result.role).toBe('lector');
      expect(mockRepository.update).toHaveBeenCalledWith('test-uid', {
        role: 'lector',
      });
      expect(mockAuth.setCustomUserClaims).toHaveBeenCalledWith('test-uid', {
        role: 'lector',
        status: 'active',
        workspaceId: 'default',
      });
    });

    it('should provision profile if missing from firestore', async () => {
      mockRepository.findById.mockResolvedValue(null);
      mockAuth.getUser.mockResolvedValue({
        uid: 'test-uid',
        email: 'test@example.com',
        displayName: 'Test User',
        photoURL: null,
        providerData: [{ providerId: 'google.com' }],
        emailVerified: true,
      } as any);

      const result = await bootstrapUserSession(mockRepository, 'test-uid');

      expect(mockAuth.getUser).toHaveBeenCalledWith('test-uid');
      expect(mockRepository.set).toHaveBeenCalled();
      expect(result.uid).toBe('test-uid');
      expect(result.role).toBe('lector');
    });

    it('should throw if status not active', async () => {
      const profile: any = { status: 'disabled' };
      mockRepository.findById.mockResolvedValue(profile);

      await expect(bootstrapUserSession(mockRepository, 'test-uid')).rejects.toThrow(
        'User access is not active.',
      );
    });
  });

  describe('updateUserRole', () => {
    it('should update role', async () => {
      const profile: any = {
        uid: 'test-uid',
        role: 'lector',
        status: 'active',
        workspaceId: 'default',
      };
      mockRepository.findById.mockResolvedValue(profile);

      await updateUserRole(mockRepository, 'test-uid', 'editor');

      expect(mockRepository.update).toHaveBeenCalledWith('test-uid', { role: 'editor' });
    });

    it('should throw if profile not found', async () => {
      mockRepository.findById.mockResolvedValue(null);

      await expect(updateUserRole(mockRepository, 'test-uid', 'editor')).rejects.toThrow(
        'Internal user profile was not found.',
      );
    });
  });

  describe('updateUserStatus', () => {
    it('should update status and claims', async () => {
      const profile: any = {
        uid: 'test-uid',
        role: 'lector',
        status: 'active',
        workspaceId: 'default',
      };
      mockRepository.findById.mockResolvedValue(profile);

      await updateUserStatus(mockRepository, 'test-uid', 'disabled');

      expect(mockRepository.update).toHaveBeenCalledWith('test-uid', { status: 'disabled' });
      expect(mockAuth.setCustomUserClaims).toHaveBeenCalledWith('test-uid', {
        role: 'lector',
        status: 'disabled',
        workspaceId: 'default',
      });
    });
  });

  describe('updateUserFullName', () => {
    it('should update full name, initials and auth displayName', async () => {
      const profile: any = {
        uid: 'test-uid',
        email: 'test@example.com',
        fullName: 'Test User',
        role: 'lector',
        status: 'active',
        workspaceId: 'default',
      };
      mockRepository.findById.mockResolvedValue(profile);

      await updateUserFullName(mockRepository, 'test-uid', 'New Name');

      expect(mockRepository.update).toHaveBeenCalledWith('test-uid', {
        fullName: 'New Name',
        initials: 'NN',
      });
      expect(mockAuth.updateUser).toHaveBeenCalledWith('test-uid', {
        displayName: 'New Name',
      });
    });

    it('should throw if profile not found', async () => {
      mockRepository.findById.mockResolvedValue(null);

      await expect(
        updateUserFullName(mockRepository, 'test-uid', 'New Name'),
      ).rejects.toThrow('Internal user profile was not found.');
    });

    it('should throw on empty full name', async () => {
      const profile: any = {
        uid: 'test-uid',
        email: 'test@example.com',
        fullName: 'Test User',
        role: 'lector',
        status: 'active',
        workspaceId: 'default',
      };
      mockRepository.findById.mockResolvedValue(profile);

      await expect(
        updateUserFullName(mockRepository, 'test-uid', '   '),
      ).rejects.toThrow('Full name is required.');
    });
  });

});
