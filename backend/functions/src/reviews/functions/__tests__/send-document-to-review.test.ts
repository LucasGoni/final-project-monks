import { CallableRequest } from 'firebase-functions/v2/https';
import { sendDocumentToReviewLogic } from '../send-document-to-review';
import { getAdminFirestore } from '../../../core/firebase/admin-app';
import { AppError } from '../../../shared/errors/app-error';

jest.mock('../../../core/firebase/admin-app.js', () => ({
  getAdminFirestore: jest.fn(),
}));

jest.mock('../../../shared/users/get-user-full-name.js', () => ({
  getUserFullName: jest.fn().mockResolvedValue('Juan Pérez'),
}));

const makeRequest = (data: object, uid = 'uid-1') =>
  ({ auth: { uid, token: {} }, data }) as unknown as CallableRequest;

describe('sendDocumentToReviewLogic', () => {
  let mockTx: { get: jest.Mock; set: jest.Mock };
  let mockReviewRef: { id: string };

  beforeEach(() => {
    jest.clearAllMocks();
    mockReviewRef = { id: 'new-rev-id' };
    mockTx = { get: jest.fn(), set: jest.fn() };

    const mockRunTransaction = jest.fn().mockImplementation(async (cb: Function) => cb(mockTx));

    const mockReviewsCollection = {
      doc: jest.fn().mockReturnValue(mockReviewRef),
      where: jest.fn().mockReturnValue({
        where: jest.fn().mockReturnValue({
          limit: jest.fn().mockReturnValue({}),
        }),
      }),
    };
    const mockDocumentsCollection = {
      doc: jest.fn().mockReturnValue({}),
    };

    (getAdminFirestore as jest.Mock).mockReturnValue({
      collection: jest.fn().mockImplementation((name: string) => {
        if (name === 'reviews') return mockReviewsCollection;
        return mockDocumentsCollection;
      }),
      runTransaction: mockRunTransaction,
    });
  });

  it('returns success when document exists and conditions are met', async () => {
    mockTx.get
      .mockResolvedValueOnce({ exists: true, data: () => ({ title: 'Doc A', ownerId: 'uid-1', isDeleted: false }) })
      .mockResolvedValueOnce({ empty: true });

    const result = await sendDocumentToReviewLogic(makeRequest({ documentId: 'doc-1' }));

    expect(result).toEqual({ success: true });
    expect(mockTx.set).toHaveBeenCalledWith(
      mockReviewRef,
      expect.objectContaining({
        documentId: 'doc-1',
        requestedById: 'uid-1',
        requestedByFullName: 'Juan Pérez',
        status: 'Pendiente',
      })
    );
  });

  it('throws invalid-argument when documentId is missing', async () => {
    await expect(sendDocumentToReviewLogic(makeRequest({}))).rejects.toThrow('Falta documentId');
  });

  it('throws not-found when document does not exist', async () => {
    mockTx.get.mockResolvedValueOnce({ exists: false });

    await expect(sendDocumentToReviewLogic(makeRequest({ documentId: 'doc-1' }))).rejects.toThrow('Documento no encontrado');
  });

  it('throws failed-precondition when document is deleted', async () => {
    mockTx.get.mockResolvedValueOnce({ exists: true, data: () => ({ ownerId: 'uid-1', isDeleted: true }) });

    await expect(sendDocumentToReviewLogic(makeRequest({ documentId: 'doc-1' }))).rejects.toThrow('El documento está eliminado');
  });

  it('throws permission-denied when caller is not the owner', async () => {
    mockTx.get.mockResolvedValueOnce({ exists: true, data: () => ({ ownerId: 'other-uid', isDeleted: false }) });

    await expect(sendDocumentToReviewLogic(makeRequest({ documentId: 'doc-1' }))).rejects.toThrow(AppError);
  });

  it('throws failed-precondition when a pending review already exists', async () => {
    mockTx.get
      .mockResolvedValueOnce({ exists: true, data: () => ({ title: 'Doc A', ownerId: 'uid-1', isDeleted: false }) })
      .mockResolvedValueOnce({ empty: false });

    await expect(sendDocumentToReviewLogic(makeRequest({ documentId: 'doc-1' }))).rejects.toThrow('Ya existe una revisión pendiente');
  });
});
