import { getAuth } from 'firebase-admin/auth';
import { getFirestore } from 'firebase-admin/firestore';
import { getAdminAuth, getAdminFirestore } from '../admin-app';

jest.mock('firebase-admin/app', () => ({
  initializeApp: jest.fn(),
}));

jest.mock('firebase-admin/auth', () => ({
  getAuth: jest.fn(),
}));

jest.mock('firebase-admin/firestore', () => ({
  getFirestore: jest.fn(),
}));

describe('admin-app', () => {
  it('should return auth instance', () => {
    const mockAuth = {};
    (getAuth as jest.Mock).mockReturnValue(mockAuth);

    const result = getAdminAuth();
    expect(result).toBe(mockAuth);
    expect(getAuth).toHaveBeenCalled();
  });

  it('should return firestore instance', () => {
    const mockFirestore = {};
    (getFirestore as jest.Mock).mockReturnValue(mockFirestore);

    const result = getAdminFirestore();
    expect(result).toBe(mockFirestore);
    expect(getFirestore).toHaveBeenCalled();
  });
});