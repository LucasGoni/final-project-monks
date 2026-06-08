import { CallableRequest } from 'firebase-functions/v2/https';
import { deleteFolderLogic } from '../delete-folder';
import { getAdminFirestore } from '../../../core/firebase/admin-app';
import { AppError } from '../../../shared/errors/app-error';

jest.mock('../../../core/firebase/admin-app.js', () => ({
  getAdminFirestore: jest.fn(),
}));

const makeRequest = (data: object, uid = 'uid-1') =>
  ({ auth: { uid, token: {} }, data }) as unknown as CallableRequest;

describe('deleteFolderLogic', () => {
  let mockTx: { get: jest.Mock; update: jest.Mock };
  let mockFolderRef: { id: string };

  beforeEach(() => {
    jest.clearAllMocks();
    mockFolderRef = { id: 'folder-1' };
    mockTx = { get: jest.fn(), update: jest.fn() };
    const mockRunTransaction = jest.fn().mockImplementation(async (cb: Function) => cb(mockTx));

    const mockChildrenQuery = { limit: jest.fn().mockReturnThis() };
    const mockDocumentsCollection = {
      doc: jest.fn().mockReturnValue(mockFolderRef),
      where: jest.fn().mockReturnValue({
        where: jest.fn().mockReturnValue(mockChildrenQuery),
      }),
    };

    const mockUsersCollection = { doc: jest.fn().mockReturnValue({ id: 'user-uid-1' }) };

    (getAdminFirestore as jest.Mock).mockReturnValue({
      collection: jest.fn().mockImplementation((name: string) => {
        if (name === 'documents') return mockDocumentsCollection;
        if (name === 'users') return mockUsersCollection;
        return {};
      }),
      runTransaction: mockRunTransaction,
    });
  });

  it('soft-deletes an empty personal folder owned by the caller', async () => {
    mockTx.get
      .mockResolvedValueOnce({
        exists: true,
        data: () => ({
          isFolder: true,
          isDeleted: false,
          ownerId: 'uid-1',
          folderScope: 'personal',
        }),
      })
      .mockResolvedValueOnce({ data: () => ({ role: 'editor' }) })
      .mockResolvedValueOnce({ empty: true, docs: [] });

    const result = await deleteFolderLogic(makeRequest({ folderId: 'folder-1' }));

    expect(result).toEqual({ success: true });
    expect(mockTx.update).toHaveBeenCalledWith(
      mockFolderRef,
      expect.objectContaining({ isDeleted: true, deletedBy: 'uid-1' }),
    );
  });

  it('throws failed-precondition when folder has children', async () => {
    mockTx.get
      .mockResolvedValueOnce({
        exists: true,
        data: () => ({
          isFolder: true,
          isDeleted: false,
          ownerId: 'uid-1',
        }),
      })
      .mockResolvedValueOnce({ data: () => ({ role: 'editor' }) })
      .mockResolvedValueOnce({ empty: false, docs: [{ id: 'child-1' }] });

    await expect(deleteFolderLogic(makeRequest({ folderId: 'folder-1' }))).rejects.toThrow(
      'La carpeta no está vacía',
    );
  });

  it('throws permission-denied for shared folder when caller is not admin', async () => {
    mockTx.get
      .mockResolvedValueOnce({
        exists: true,
        data: () => ({
          isFolder: true,
          isDeleted: false,
          ownerId: 'uid-1',
          folderScope: 'shared',
        }),
      })
      .mockResolvedValueOnce({ data: () => ({ role: 'editor' }) });

    await expect(deleteFolderLogic(makeRequest({ folderId: 'folder-1' }))).rejects.toThrow(AppError);
  });

  it('throws invalid-argument when folderId is missing', async () => {
    await expect(deleteFolderLogic(makeRequest({}))).rejects.toThrow(AppError);
  });
});
